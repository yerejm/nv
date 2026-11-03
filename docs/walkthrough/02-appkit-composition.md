# 02 — Let AppKit construct the application

Follow nib construction into a usable window, including the barrier that waits for related views.

Source baseline: `8abf20a`. Last checked against source: 2026-10-11. See the [maintenance guide](maintenance.md) before relying on this chapter for a later revision.

[Previous: 01](01-build-and-entry-points.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 03](03-launch-and-collection.md)

## Source route

**Read in order:** [main.m](../../Sources/Application/main.m), [MainMenu.xib](../../Resources/Base.lproj/MainMenu.xib), [AppController.h](../../Sources/Application/AppController.h), then `init`, `awakeFromNib`, `outletObjectAwoke` and `setupViewsAfterAppAwakened` in [AppController.m](../../Sources/Application/AppController.m).

## How the code works

`main` hands control to `NSApplicationMain`. The main nib supplies the application controller, main window, custom search field, table, split view, editor and menu wiring. Follow the outlet connections rather than searching for every object in a constructor.

`awakeFromNib` builds the search toolbar and title accessory, establishes delegates and hooks modifier-key monitoring. `outletObjectAwoke` acts as an initialization barrier: setup waits for five participating objects to report that they have awakened. The later setup restores pane geometry, creates the word-count view, configures columns and establishes the focus loop.

## Checkpoint

Explain why a menu action can work even though `main.m` never mentions its controller, and why `setupViewsAfterAppAwakened` is separate from one object's `awakeFromNib`.

**Expected explanation:** A nib action connects a menu or control to an Objective-C selector, sometimes through the First Responder. The controller does not have to be constructed in main.m. Setup that needs all five participating objects belongs after their awakening barrier; one object's awakeFromNib cannot assume all its collaborators have finished their own setup.

**Optional breakpoint:** `-[AppController setupViewsAfterAppAwakened]`.

---

[Previous: 01](01-build-and-entry-points.md) · [Walkthrough index](../code-walkthrough.md) · [Next: 03](03-launch-and-collection.md)
