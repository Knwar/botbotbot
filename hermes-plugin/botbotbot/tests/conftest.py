"""Test doubles for the parts of Hermes the plugin touches: a gateway runner with the connector's
push adapter, a plugin ctx, and a Hermes home. No Hermes install is needed."""

import sys
import time
import types
from pathlib import Path
from types import SimpleNamespace

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))  # hermes-plugin/, so `import botbotbot` works


class FakePushAdapter:
    """Stands in for the connector's PushAdapter: records every send."""

    def __init__(self, extra=None):
        self.platform = SimpleNamespace(value="push")
        self.config = SimpleNamespace(extra=dict(extra or {}))
        self.sent = []

    async def send(self, chat_id, content, reply_to=None, metadata=None):
        self.sent.append({"chat_id": chat_id, "content": content, "metadata": dict(metadata or {})})
        return SimpleNamespace(success=True, error=None)


class FakeCtx:
    """The bits of PluginContext the plugin uses, with the turn facts a test sets."""

    def __init__(self, config=None, plugins=("hermes-mobile-app-connector",)):
        self.config = dict(config or {})
        self.plugins = set(plugins)
        self.hooks = {}
        self.unload = []
        self.facts = {"in_delegated_child": False, "current_cron_execution": None, "session_source": "",
                      "session_surface": "", "turn_client": None, "active_clients": []}

    def register_hook(self, name, callback):
        self.hooks.setdefault(name, []).append(callback)

    def on_unload(self, callback):
        self.unload.append(callback)

    def get_config(self, key, default=None):
        return self.config.get(key, default)

    def has_plugin(self, plugin_id):
        return plugin_id in self.plugins

    def __getattr__(self, name):
        facts = self.__dict__.get("facts", {})
        if name in facts:
            return lambda *a, **k: facts[name]
        raise AttributeError(name)


@pytest.fixture
def hermes(tmp_path, monkeypatch):
    """A Hermes home, a running gateway serving `default` and `scout`, each with a push adapter."""
    home = tmp_path / "hermes"
    (home / "profiles" / "scout").mkdir(parents=True)
    state = SimpleNamespace(home=home, current=home)

    constants = types.ModuleType("hermes_constants")
    constants.get_hermes_home = lambda: state.current
    constants.get_hermes_dir = lambda new, old, home=None: Path(home or state.current) / new
    monkeypatch.setitem(sys.modules, "hermes_constants", constants)

    default_push, scout_push = FakePushAdapter(), FakePushAdapter()
    runner = SimpleNamespace(adapters={"push": default_push, "telegram": SimpleNamespace(platform=SimpleNamespace(value="telegram"))},
                             _profile_adapters={"scout": {"push": scout_push}}, _primary_profile_name="default")
    state.runner = runner
    run = types.ModuleType("gateway.run")
    run._gateway_runner_ref = lambda: state.runner
    monkeypatch.setitem(sys.modules, "gateway.run", run)
    monkeypatch.delenv("HERMES_MOBILE_PUSH_HOOK_PLATFORMS", raising=False)
    monkeypatch.delenv("HERMES_KANBAN_TASK", raising=False)

    from botbotbot import push
    push._logged.clear()
    state.default_push, state.scout_push = default_push, scout_push
    return state


def wait_for(predicate, timeout=3.0):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        if predicate():
            return True
        time.sleep(0.01)
    return predicate()


def settle(seconds=0.15):
    """Give background sends a moment, for tests that expect none."""
    time.sleep(seconds)
