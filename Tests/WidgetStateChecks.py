"""Check SwiftUI wiring that the Foundation-only phase tests cannot exercise."""
from pathlib import Path
import unittest

root = Path(__file__).resolve().parents[1]
garage = (root / "PresenceWidget/GarageWidget.swift").read_text()
activity = (root / "PresenceWidget/PresenceWidget.swift").read_text()


class WidgetStateChecks(unittest.TestCase):
    def test_garage_has_no_live_vehicle_state(self):
        self.assertIn("policy: .never", garage)
        for family, labels in [
            ("case .accessoryCircular:", ["车锁未知"]),
            ("case .accessoryInline:", ["续航未知", "车锁未知"]),
            ("case .accessoryRectangular:", ["续航未知", "车锁未知"]),
            ("default:", ["续航未知", "车锁未知", "车控未接通"]),
        ]:
            with self.subTest(family=family):
                body = garage.split(family, 1)[1].split("case ", 1)[0].split("default:", 1)[0]
                for label in labels:
                    self.assertIn(label, "".join(body.split()))

    def test_controls_are_preview_links(self):
        self.assertIn(".widgetURL(GarageRoute.status.url)", garage)
        self.assertIn("Link(destination: route.url)", garage)
        self.assertIn("打开车控预览，未接通", garage)
        for route in ("lock", "unlock", "climate", "locate"):
            self.assertIn(f"shortcut(.{route})", garage)
        self.assertNotIn("Button(", garage)

    def test_lock_screen_and_island_share_phase_and_details(self):
        lock, island = activity.split("dynamicIsland:", 1)
        for surface in (lock, island):
            self.assertIn("let phase = displayPhase(context)", surface)
            self.assertIn("details(context, phase: phase)", surface)
            self.assertIn("车控未接通", surface)
        for field in ("stale: context.isStale", "start: context.state.guideStart",
                      "status: context.state.status"):
            self.assertIn(field, activity)
        compact = island.split("compactTrailing:", 1)[1].split("minimal:", 1)[0]
        details = island.split("private func details", 1)[1]
        for phase, short, full in [
            ("stale", "过期", "信息已过期"),
            ("finished", "到时", "计时结束"),
            ("interrupted", "中断", "PresenceDisplay.statusText"),
            ("status", "BLE", "PresenceDisplay.statusText"),
            ("countdown(let interval)", "timerInterval: interval", "timerInterval: interval"),
        ]:
            for view, marker in ((compact, short), (details, full)):
                with self.subTest(phase=phase, marker=marker):
                    branch = view.split(f"case .{phase}:", 1)[1].split("case ", 1)[0]
                    self.assertIn(marker, branch)


if __name__ == "__main__":
    unittest.main()
