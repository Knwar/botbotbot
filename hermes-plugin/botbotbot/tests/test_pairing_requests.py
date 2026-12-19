import json
import time

import botbotbot
from botbotbot import pairing_requests
from conftest import FakeCtx, settle, wait_for

SALT, HASH = "a1" * 16, "f0" * 32


def write_pending(home, platform, entries):
    directory = home / "platforms" / "pairing"
    directory.mkdir(parents=True, exist_ok=True)
    (directory / f"{platform}-pending.json").write_text(json.dumps(entries))


def entry(name="Alice", created=None, user_id="4242"):
    return {"hash": HASH, "salt": SALT, "user_id": user_id, "user_name": name,
            "created_at": time.time() if created is None else created}


def test_reads_only_live_hashed_requests(tmp_path):
    write_pending(tmp_path, "telegram", {
        "0123456789abcdef": entry(),
        "ABCD2345": {"code": "ABCD2345", "user_id": "1", "created_at": time.time()},  # pre-hash: key is the code
        "fedcba9876543210": entry(created=time.time() - 7200),  # expired
    })
    (tmp_path / "platforms" / "pairing" / "_rate_limits.json").write_text("{}")
    found = pairing_requests.read_pending(tmp_path / "platforms" / "pairing")
    assert [(r["platform"], r["request_id"], r["user_name"]) for r in found] == [("telegram", "0123456789abcdef", "Alice")]


def test_new_request_pushes_once_and_old_ones_never(hermes):
    write_pending(hermes.home, "telegram", {"aaaaaaaaaaaaaaaa": entry("Old", created=time.time() - 60)})
    watcher = pairing_requests.PairingWatcher(FakeCtx(), hermes.home, lambda: True)
    assert watcher.poll() == []  # waiting before the watcher started: seen, not pushed
    write_pending(hermes.home, "telegram", {"aaaaaaaaaaaaaaaa": entry("Old", created=time.time() - 60),
                                            "bbbbbbbbbbbbbbbb": entry("Alice")})
    assert [r["request_id"] for r in watcher.poll()] == ["bbbbbbbbbbbbbbbb"]
    assert watcher.poll() == []
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)
    sent = hermes.default_push.sent[0]
    assert sent["content"] == "Alice wants to talk to default on Telegram."
    assert sent["metadata"] == {"kind": "pairing", "title": "Pairing request", "subtitle": "default",
                                "thread_id": "pairing-default", "profile": "default", "platform": "telegram",
                                "source": "telegram", "request_id": "bbbbbbbbbbbbbbbb"}


def test_no_pairing_code_or_identity_in_the_push(hermes):
    watcher = pairing_requests.PairingWatcher(FakeCtx(), hermes.home, lambda: True)
    watcher.poll()
    write_pending(hermes.home, "whatsapp", {"cccccccccccccccc": entry("", user_id="+15551234567")})
    watcher.poll()
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)
    sent = json.dumps(hermes.default_push.sent)
    assert SALT not in sent and HASH not in sent and "+15551234567" not in sent
    assert hermes.default_push.sent[0]["content"] == "Someone wants to talk to default on WhatsApp."


def test_each_bot_watches_its_own_requests(hermes):
    scout = hermes.home / "profiles" / "scout"
    watcher = pairing_requests.PairingWatcher(FakeCtx(), scout, lambda: True)
    watcher.poll()
    write_pending(scout, "discord", {"dddddddddddddddd": entry("Bob")})
    watcher.poll()
    assert wait_for(lambda: len(hermes.scout_push.sent) == 1)
    assert hermes.default_push.sent == []
    assert hermes.scout_push.sent[0]["metadata"]["profile"] == "scout"


def test_switched_off_marks_requests_seen(hermes):
    on = {"value": False}
    watcher = pairing_requests.PairingWatcher(FakeCtx(), hermes.home, lambda: on["value"])
    watcher.poll()
    write_pending(hermes.home, "telegram", {"eeeeeeeeeeeeeeee": entry()})
    assert watcher.poll() == []
    on["value"] = True
    assert watcher.poll() == []  # switching it back on does not replay requests from before
    settle()
    assert hermes.default_push.sent == []


def test_no_connector_no_push(hermes):
    hermes.runner.adapters = {}
    watcher = pairing_requests.PairingWatcher(FakeCtx(plugins=()), hermes.home, lambda: True)
    watcher.poll()
    write_pending(hermes.home, "telegram", {"ffffffffffffffff": entry()})
    watcher.poll()
    settle()
    assert hermes.default_push.sent == []


def test_waits_for_the_gateway(hermes):
    runner, hermes.runner = hermes.runner, None
    write_pending(hermes.home, "telegram", {"1111111111111111": entry("Early")})  # after start, before the gateway
    watcher = pairing_requests.PairingWatcher(FakeCtx(), hermes.home, lambda: True, clock=lambda: time.time() - 5)
    assert watcher.poll() == []
    hermes.runner = runner
    assert [r["user_name"] for r in watcher.poll()] == ["Early"]


def test_register_and_unload_stop_the_watcher(hermes):
    ctx = FakeCtx(config={"pairing_poll_seconds": 5})
    botbotbot.register(ctx)
    assert set(ctx.hooks) == {"on_session_end", "api_request_error", "pre_api_request"}
    watchers = [cb.__self__ for cb in ctx.unload if isinstance(getattr(cb, "__self__", None), pairing_requests.PairingWatcher)]
    assert len(watchers) == 1 and wait_for(lambda: watchers[0].running)
    for callback in ctx.unload:
        callback()
    assert wait_for(lambda: not watchers[0].running)
