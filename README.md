# valance_ui

Flutter port of **Valance UI** — the flat-geometric, zero-shadow Material 3
Expressive design system used by *The Valence Project*.

This repository is the standalone Flutter package. The Vue source monorepo is
kept separately and is not required to consume the package.

```yaml
dependencies:
  valance_ui:
    git:
      url: git@github.com:Mizauka/ValanceUIFlutter.git
      ref: main
  material_ui: ^1.11.1
```

Wrap an app with `VlThemeController`, `VlLocaleController`, `VlScaleScope` and
`VlThemeRippleHost`; then use the `context.vl` theme tokens and `context.vlScale`
metrics from anywhere below.

```dart
final theme = VlThemeController();
final locale = VlLocaleController();

MaterialApp(
  theme: theme.materialTheme,
  home: VlThemeRippleHost(
    controller: theme,
    child: VlScaleScope(
      scale: VlScaleMetrics.fromWidth(width),
      child: const MyWorkbench(),
    ),
  ),
);
```

## Component inventory

- **Theme / engine** — `VlThemeController`, `VlThemeTokens`, `VlAccentColors`,
  `VlScaleMetrics`, `VlScaleScope`, `VlThemeRippleHost`, `VlLocaleController`,
  `MonetHarmonyMode`, standard + Pride palettes, HSL/contrast helpers, 35 M3
  Expressive morphing shapes.
- **Icons** — 88 registry icons with a hand-authored SVG path parser (`VlIcon`).
- **Primitives** — `VlButton`, `VlIconButton`, `VlBadge`, `VlTag`, `VlDivider`,
  `VlAvatar`, `VlKbd`, `VlShape`.
- **Forms** — `VlInput`, `VlTextarea`, `VlSelect`, `VlSwitch`, `VlCheckbox`,
  `VlRadioGroup`, `VlSlider`, `VlStepper`, `VlSegmentedControl`,
  `VlPalettePicker`, `VlCalendar`, `VlDatePicker`, `VlTimePicker`,
  `VlDateTimePicker`, `VlTagInput`, `VlFileDropzone`.
- **Navigation** — `VlTitleBar`, `VlActivityBar`, `VlSideNav`, `VlNavRail`,
  `VlBottomDock`, `VlTabBar`, `VlTabs`, `VlBreadcrumb`, `VlPagination`,
  `VlStatusBar`, `VlSteps`, `VlBackTop`.
- **Layout** — `VlScrollArea`, `VlSplitPane`, `VlPushDrawer`, `VlPanel`,
  `VlCard`, `VlAccordion`, `VlPullRefresh`, `VlWorkbenchShell`, `VlSnapPager`.
- **Overlays** — `VlDockSheet`, `VlSheet`, `VlDialogCard` / `showVlDialog`,
  `VlToastController` / `VlToastOverlay`, `VlTooltip`, `VlDropdown`,
  `VlPopover`, `VlPopconfirm`, `VlContextMenu`, `showVlCommandPalette`.
- **Data display** — `VlProgress`, `VlAlert`, `VlEmptyState`, `VlSkeleton`,
  `VlTable`, `VlStatTile`, `VlColorSwatch`, `VlLineChart`, `VlTimeline`.

## Demo app

`example/` contains a responsive Android/Windows component catalog built on
this package. It exercises the theme engine, palette picker, forms, navigation,
data display, overlays and the shared flat layout standards.

```bash
cd example
flutter pub get
flutter run -d windows
flutter build apk --release
flutter build windows --release
```

## Motion and interaction

- 480 ms circular theme-reveal (`VlThemeRippleHost`) with captured old frame.
- Sliding-pill segmented controls with drag-scrub selection; morph-grid variants
  use M3 shape morph buttons.
- Activity bar 0 px-square ↔ true-circle transitions; nav rail/dock sliding
  indicators; snap pager slide + fade; direction-aware workbench transitions.
- Push drawer edge gesture with 1:1 translation and >45 % settle threshold.
- Dock sheet three-detent drag; modal sheet backdrop; keyboard focus rings and
  Enter/Space activation on buttons.
- Touch and mouse hover feedback built from `AnimatedContainer` /
  `AnimatedPositioned` only; no shadows or blur.

## Tests

```bash
flutter analyze
flutter test
flutter test --update-goldens test/valance_ui_gallery_golden_test.dart
```

- `valance_ui_gallery_golden_test.dart` renders the shared primitives, theme
  engine, palette picker and line chart in light and dark at 2× DPR.
- `valance_ui_catalog_test.dart` renders the form, data-display and navigation
  catalog (inputs, select, date/time pickers, tables, timeline, tabs, dock,
  rail, cards, accordion and more) and asserts no layout exceptions.
- `valance_ui_overlays_test.dart` verifies the anchored dropdown, popover and
  popconfirm menus open, dismiss on outside click, and invoke their callbacks.
- `valance_ui_layout_test.dart` renders split pane, push drawer, dock sheet,
  snap pager and pull refresh in bounded hosts.
- `valance_ui_motion_test.dart` verifies the snap-pager overlay transition,
  push-drawer settle animation and theme circular-reveal settle path.
