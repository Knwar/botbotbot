import sys
import types
from types import SimpleNamespace

import pytest

from botbotbot import failed_reply
from conftest import FakeCtx, settle, wait_for


def make(ctx=None, states=None, enabled=True, **kwargs):
    ctx = ctx or FakeCtx()
    states = list(states or [])

    def read_state(home, session_id):
        return states.pop(0) if len(states) > 1 else (states[0] if states else "done")

    replies = failed_reply.FailedReplies(ctx, lambda: enabled, read_state=read_state,
                                         check_after=kwargs.pop("check_after", 0.02), **kwargs)
    return ctx, replies


def end(replies, **fields):
    replies.on_session_end(**{"session_id": "s1", "turn_id": "t1", "platform": "cli", **fields})


def test_failed_turn_pushes_once(hermes):
    _, replies = make()
    end(replies, failed=True, completed=False)
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)
    sent = hermes.default_push.sent[0]
    assert sent["content"] == "default couldn't finish a reply."
    meta = sent["metadata"]
    assert meta["kind"] == "failure" and meta["profile"] == "default" and meta["session_id"] == "s1"
    assert meta["thread_id"] == "s1" and meta["title"] == "Reply failed"
    end(replies, failed=True, completed=False)  # the same turn again
    settle()
    assert len(hermes.default_push.sent) == 1


@pytest.mark.parametrize("fields", [
    {"failed": True, "interrupted": True},    # the user stopped it
    {"completed": True, "failed": False},     # a normal reply: the connector pushes it
    {"completed": False, "failed": False},
])
def test_not_a_failure(hermes, fields):
    _, replies = make()
    end(replies, **fields)
    settle()
    assert hermes.default_push.sent == []


def test_delegated_turns_are_skipped(hermes):
    ctx, replies = make()
    end(replies, failed=True, platform="subagent")
    ctx.facts["in_delegated_child"] = True
    end(replies, failed=True, session_id="s2")
    settle()
    assert hermes.default_push.sent == []


def test_scheduled_tasks_are_skipped(hermes):
    ctx, replies = make()
    end(replies, failed=True, platform="cron")
    end(replies, failed=True, platform="local", session_id="cron_abc_20261219_010101")
    ctx.facts["current_cron_execution"] = SimpleNamespace(job_id="abc", job_name="daily")
    end(replies, failed=True, session_id="s3")
    settle()
    assert hermes.default_push.sent == []


def test_unattended_runs_are_skipped(hermes, monkeypatch):
    ctx, replies = make()
    end(replies, failed=True, session_id="kanban_1")
    ctx.facts["session_source"] = "oneshot"
    end(replies, failed=True, session_id="s4")
    ctx.facts["session_source"] = ""
    monkeypatch.setenv("HERMES_KANBAN_TASK", "t-9")
    end(replies, failed=True, session_id="s5")
    settle()
    assert hermes.default_push.sent == []


def test_chat_apps_notify_on_their_own_unless_named(hermes, monkeypatch):
    _, replies = make()
    end(replies, failed=True, platform="telegram")
    settle()
    assert hermes.default_push.sent == []
    monkeypatch.setenv("HERMES_MOBILE_PUSH_HOOK_PLATFORMS", "telegram")
    end(replies, failed=True, platform="telegram", session_id="s6")
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)


def test_api_server_turns_push(hermes):
    _, replies = make()
    end(replies, failed=True, platform="api_server")
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)
    assert hermes.default_push.sent[0]["metadata"]["platform"] == "api_server"


def test_app_session_reports_its_creation_label(hermes):
    ctx, replies = make()
    ctx.facts["session_source"] = "gui"
    end(replies, failed=True, platform="local")
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)
    assert hermes.default_push.sent[0]["metadata"]["source"] == "gui"


def test_secondary_profile_uses_its_own_adapter(hermes):
    hermes.current = hermes.home / "profiles" / "scout"
    _, replies = make()
    end(replies, failed=True)
    assert wait_for(lambda: len(hermes.scout_push.sent) == 1)
    assert hermes.default_push.sent == []
    assert hermes.scout_push.sent[0]["metadata"]["profile"] == "scout"


def test_no_connector_no_push(hermes):
    hermes.runner.adapters = {"telegram": hermes.runner.adapters["telegram"]}
    _, replies = make(ctx=FakeCtx(plugins=()))
    end(replies, failed=True)
    settle()
    assert hermes.default_push.sent == []


def test_switched_off(hermes):
    _, replies = make(enabled=False)
    end(replies, failed=True)
    settle()
    assert hermes.default_push.sent == []


def test_quiet_while_the_user_is_at_a_computer(hermes):
    hermes.default_push.config.extra["quiet_while_active"] = True
    ctx, replies = make()
    ctx.facts["turn_client"] = {"kind": "desktop", "name": "hermes-desktop"}
    ctx.facts["active_clients"] = [{"kind": "desktop", "idle_seconds": 12, "can_alert": True}]
    end(replies, failed=True)
    settle()
    assert hermes.default_push.sent == []
    ctx.facts["active_clients"] = [{"kind": "desktop", "idle_seconds": 900, "can_alert": True}]  # away
    end(replies, failed=True, session_id="s7")
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)


def error(replies, **fields):
    replies.on_api_request_error(**{"session_id": "s1", "turn_id": "t1", "platform": "cli", "retryable": False, **fields})


def test_provider_error_that_ends_the_turn_pushes(hermes):
    _, replies = make(states=["failed"])
    error(replies)
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)
    assert hermes.default_push.sent[0]["metadata"]["kind"] == "failure"


def test_provider_error_then_retry_does_not_push(hermes):
    _, replies = make(states=["failed"], check_after=0.2)
    error(replies)
    replies.on_api_request(session_id="s1", turn_id="t1")  # a retry or a fallback provider
    settle(0.4)
    assert hermes.default_push.sent == []


def test_provider_error_while_backing_off_then_fails(hermes):
    _, replies = make(states=["open", "open", "failed"])
    error(replies, retryable=True)
    assert wait_for(lambda: len(hermes.default_push.sent) == 1)


def test_provider_error_then_recovered_reply(hermes):
    _, replies = make(states=["done"])
    error(replies, retryable=True)
    settle(0.3)
    assert hermes.default_push.sent == []


def test_provider_error_and_session_end_push_once(hermes):
    _, replies = make(states=["failed"])
    error(replies)
    end(replies, failed=True)
    settle(0.3)
    assert len(hermes.default_push.sent) == 1


def test_provider_error_in_a_delegated_or_cron_turn(hermes):
    ctx, replies = make(states=["failed"])
    error(replies, platform="subagent")
    error(replies, platform="cron", session_id="s2")
    settle(0.3)
    assert hermes.default_push.sent == []


def test_gives_up_on_a_turn_that_never_ends(hermes):
    _, replies = make(states=["open"], give_up_after=0.1)
    error(replies)
    settle(0.4)
    assert hermes.default_push.sent == [] and replies._armed == {}


def test_unload_stops_pending_checks(hermes):
    _, replies = make(states=["failed"], check_after=0.2)
    error(replies)
    replies.stop()
    settle(0.4)
    assert hermes.default_push.sent == []


def row(role, kind=None, meta=None, tool_calls=None):
    return SimpleNamespace(role=role, display_kind=kind, display_metadata=meta, tool_calls=tool_calls)


@pytest.fixture
def transcript(monkeypatch):
    rows = []

    class Store:
        messages = SimpleNamespace(read_transcript=lambda session_id, request: list(rows))

        def __enter__(self):
            return self

        def __exit__(self, *exc):
            return False

    assembly = types.ModuleType("persistence_assembly")
    assembly.open_persistence_reader = lambda target: Store()
    messages = types.ModuleType("persistence.conversation.messages")
    messages.TranscriptRead = lambda **kwargs: kwargs
    for name, module in [("persistence", types.ModuleType("persistence")),
                         ("persistence.conversation", types.ModuleType("persistence.conversation")),
                         ("persistence.conversation.messages", messages), ("persistence_assembly", assembly)]:
        monkeypatch.setitem(sys.modules, name, module)
    return rows


def test_transcript_states(transcript):
    state = lambda: failed_reply.last_row_state("/home", "s1")  # noqa: E731
    assert state() == "open"
    transcript[:] = [row("user")]
    assert state() == "open"
    transcript[:] = [row("user"), row("assistant", "failed_turn", {"error": "HTTP 400: refused"}), row("session_meta")]
    assert state() == "failed"
    transcript[:] = [row("user"), row("assistant", "failed_turn", {})]  # a stopped turn: no error
    assert state() == "done"
    transcript[:] = [row("user"), row("assistant", None, None, tool_calls=[{"id": "c1"}])]
    assert state() == "open"
    transcript[:] = [row("user"), row("assistant", None, None)]
    assert state() == "done"
