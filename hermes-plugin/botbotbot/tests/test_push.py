import logging
import sys
from types import SimpleNamespace

from botbotbot import push
from conftest import FakeCtx, FakePushAdapter


def test_finds_each_profiles_own_push_adapter(hermes):
    assert push.live_push_adapter("default") is hermes.default_push
    assert push.live_push_adapter("scout") is hermes.scout_push


def test_never_borrows_another_profiles_adapter(hermes):
    hermes.runner._profile_adapters["scout"] = {}  # scout's push platform did not start
    assert push.live_push_adapter("scout") is None
    assert push.live_push_adapter("unknown") is None


def test_primary_profile_that_is_not_default(hermes):
    hermes.runner._primary_profile_name = "main"
    assert push.live_push_adapter("main") is hermes.default_push


def test_no_gateway_in_this_process(hermes, monkeypatch):
    hermes.runner = None
    assert push.live_push_adapter("default") is None and not push.gateway_running()
    monkeypatch.delitem(sys.modules, "gateway.run")
    assert push.live_push_adapter("default") is None and not push.gateway_running()


def test_no_connector_logs_once(hermes, caplog):
    hermes.runner.adapters = {}
    ctx = FakeCtx(plugins=())
    with caplog.at_level(logging.INFO):
        assert push.find_adapter(ctx, "default") is None
        assert push.find_adapter(ctx, "default") is None
    lines = [r for r in caplog.records if "not installed or not enabled" in r.getMessage()]
    assert len(lines) == 1


def test_profile_and_bot_names(tmp_path):
    assert push.profile_of_home(tmp_path / "profiles" / "scout") == "scout"
    assert push.profile_of_home(tmp_path) == "default"
    home = tmp_path / "profiles" / "scout"
    home.mkdir(parents=True)
    assert push.bot_name(home, "scout") == "scout"
    (home / "profile.yaml").write_text("display_name: Scout the Bot\n")
    assert push.bot_name(home, "scout") == "Scout the Bot"


def test_send_in_background_reports_failure(caplog):
    class Refusing(FakePushAdapter):
        async def send(self, chat_id, content, reply_to=None, metadata=None):
            return SimpleNamespace(success=False, error="HTTP 404")

    with caplog.at_level(logging.WARNING):
        push.send_in_background(Refusing(), "x", {}, what="test").join(2)
    assert any("not delivered" in r.getMessage() for r in caplog.records)
