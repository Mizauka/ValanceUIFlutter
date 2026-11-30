## 0.2.1

- Add shared flat layout standards from the Valence workbench:
  `VlPanelHeader`, `VlWorkspaceHeader`, `VlSectionHeader`, `VlSubHeader`,
  `VlSectionDivider`, `VlGroupSectionBar`, `VlContextBar`,
  `VlTimelineDateRow` and `VlTimelineEntryRow`.
- Add `example/`, a responsive Android/Windows component and motion catalog.
- Add a standards regression test covering the shared flat layout primitives.

## 0.2.0

- Predictive back for dialogs and date/time pickers.
- Stable push-drawer geometry, nonlinear corner reveal and borderless drawer.
- Safe-area-aware dock sheet navigation and expanded color handoff.
- Palette strategy controls, system/custom palette entries and 3×3 Pride grid.
- Mobile Dose/Feeling horizontal page transitions.

## 0.1.0

- Initial Flutter port of Valance UI: theme engine, palettes, 35 M3 shape
  morphs, 88 icons, primitives, forms/pickers, navigation, layout, overlays,
  data display/charts, locale controller and motion tokens.
- Material import moved to the Flutter 3.50 `material_ui` package.
- Added keyboard activation/focus rings for `VlButton` and `VlIconButton`.
- Added callbacks, tooltips and mobile adaptive metrics used by the Valence
  workbench port.
- Replaced modal `VlPopover` / `VlPopconfirm` and Material `PopupMenuButton`
  dropdown behaviour with anchored `MenuAnchor` flyouts, outside-click/Escape
  dismissal, shortcuts, dividers and danger/disabled menu states.
- Added keyboard activation and focus rings to buttons, icon buttons, activity
  bar, side-nav, tabs, bottom dock, segmented controls, breadcrumb, pagination
  and back-to-top via `VlFocusable`.
- Added catalog, anchored-overlay, layout and motion regression tests.
- Right-aligned dropdowns now align their trailing edge to the trigger, matching
  the Vue chart export menu.
