# Repository instructions

## Keep documentation and diagrams current

Documentation maintenance is part of every relevant implementation change. Before completing changes to application code, resources, configuration, build tooling or tests, use the [maintenance guide](docs/walkthrough/maintenance.md) to identify affected documentation. Follow callers and callbacks beyond its change-impact map when necessary.

- Update [user behavior design](docs/user-behavior-design.md) when observable actions, defaults, limits, selection/focus states or failure behavior change.
- Update [architecture](docs/architecture.md) when ownership, representations, invariants, event ordering, persistence, compatibility or resource lifetimes change.
- Update affected [walkthrough chapters](docs/walkthrough) when source entry points, implementation traces, examples, checkpoint answers or test references change. Keep the [walkthrough index](docs/code-walkthrough.md), chapter navigation and incoming links correct when files move or chapters change.
- Update each affected Mermaid diagram together with its surrounding explanation. Check states, branches, ordering, labels and cleanup paths against the final implementation. Keep diagrams beside their explanations and link to them rather than maintaining duplicate copies.

Make these updates in the same change as the implementation; do not leave known inaccuracies for a later documentation task. Review documentation even for refactors that preserve user-visible behavior, because source routes and architecture may still change. Avoid unrelated rewrites when existing documentation remains accurate. If no documentation update is needed, state that documentation impact was reviewed and briefly explain why in the completion summary.

Validate changed file/heading links, symbol references, chapter navigation and Markdown fences. Render changed Mermaid diagrams and inspect them for syntax errors, overlapping labels and readability. If rendering is unavailable, report that limitation explicitly. These structural checks do not replace source review or the appropriate tests for changed behavior.

Maintain the source baseline and review date only for documents actually checked. Follow the maintenance guide's convention for uncommitted implementation changes; do not claim an unreviewed chapter matches a newer revision. Keep the guides focused on the current implementation and use Git history for earlier behavior.
