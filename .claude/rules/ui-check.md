---
paths:
  - "lib/features/*/presentation/**"
  - "lib/core/widgets/**"
  - "lib/shared/widgets/**"
---

# UI check

Two parts, in the app's default language at its phone size. When one fails, fix the shared
piece that causes it, not the one screen.

## In the rendered pictures (`test/helpers/render_screen.dart`)

Each new screen in data, loading, empty and error, compared with its design
image (`build/screens/<screen>-<state>.png` next to
`design/screens/phone/<name>.jpg`).

Design images are full-length captures, often taller than one screen. Before
comparing, check the image's real size (`sips -g pixelWidth -g pixelHeight`)
and work out its scale from the phone's width in points. Compare the first
screen only against the top one screen's height, and measure sizes on crops at
the same scale as the render. Never judge sizes from a scaled-down view of the
whole image.

Match the design exactly only at the design's own size. At other phone sizes,
with large text (2.0×; 3.1× on the main screens) and on tablets without their own design, check only that
nothing breaks: no overflow, no cut-off text, tap targets of at least 48 pt,
nothing hidden behind the bottom bar. Never squeeze a layout to copy the
picture at another size.

1. **Matches its design image**: layout, elements, order, text, colours,
   spacing. Every difference left is listed ("DESIGN DIFF: screen, what,
   reason").
2. **Section headers**: title at the start, "see all" at the far end.
3. **Even cards**: cards in a row or grid have equal heights.
4. **Floating cards on top**: a card over the header is drawn over it.
5. **Long text** cut with "…" where the design does.
6. **Navigation is never a skeleton**: while loading, back, title, bottom bar
   and header actions stay real; only content is skeletonized.
7. **No debug clutter** over content.
8. Text scale 2.0 (3.1 on the main screens) and a 360-wide phone don't clip,
   and the screen passes the tap-target, label and contrast guidelines (the
   accessibility sweep, [testing.md](testing.md) "Accessibility").

## On the simulator (only what a picture can't show)

1. **Clean tab switch**: switching bottom-bar tabs shows no flash or blank
   frame.
2. **No stale data**: going from item A to item B never shows A's data or
   photo while B loads; images load without a flash.
3. **Keyboard**: fields and sheet buttons stay visible above it.
4. **Scrolling**: scroll to the end; nothing hides behind the bottom bar or the
   header, the last row is fully visible.
5. **Real taps**: back and the bottom bar work; every button and link does
   something.

## In the code

1. **RTL icons**: direction icons (back, chevrons, arrows) mirror in RTL.
2. **Image sizes**: every network image is a `CachedImage` with a size before
   it loads (`width`+`height` or `aspectRatio`); it decodes at that box size.
3. **Long lists** are built lazily (`ListView.builder` or slivers).
