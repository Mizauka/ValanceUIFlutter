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
