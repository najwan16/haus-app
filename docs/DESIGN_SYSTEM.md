# HAUS Design System — PART 04

## Design direction

HAUS uses a calm, hydration-focused visual language: sea-blue actions, ink-blue text, mist background, and mint supporting surfaces. The design keeps content-first cards and avoids decorative animation or new dependencies.

## Tokens

| Token | Value | Usage |
|---|---|---|
| `sea` | `#157DA6` | Primary action, links, active controls |
| `ink` | `#17364A` | Body and heading text |
| `mist` | `#F4F9FB` | Page background |
| `mint` | `#DFEFEF` | Logo and positive supporting surfaces |
| Panel radius | 24 px | Primary content cards |
| Control radius | 16 px | Inputs and buttons |
| Minimum control height | 48–54 px | Touch and keyboard usability |
| Content max width | 680 px | Mobile-first web presentation |

## Component rules

- `PagePad` centers content, uses 20 px mobile horizontal padding, and expands to 32 px on wider web viewports.
- `HausPanel` is the standard content surface with a light border and restrained shadow.
- `SectionHeader` is exposed as an accessibility header for screen readers.
- `InfoNotice` is a full-width, high-contrast informational/error surface and announces dynamic content as a live region.
- Primary actions use filled sea-blue buttons; secondary actions use outlined controls.
- Icon-only actions in schedule editing have tooltips and retain the Material minimum touch target.
- Progress uses a semantic label and percentage value in addition to visual fill.

## Screen guidance

| Screen | UX focus | Responsive behavior |
|---|---|---|
| Auth | One clear form and readable validation | Centered constrained form; scrollable on short screens |
| Profile | Simple onboarding with explicit units | Single-column form; scrollable content |
| Plan | Preview before activation | Single-column schedule editor; controls remain reachable on narrow widths |
| Home | Progress first, next action second | Constrained dashboard with pull-to-refresh and readable status rows |
| Evidence | Camera/upload state clarity | Preview and submit controls remain below content in a scrollable page |
| History | Date context and empty state | Date control plus scrollable results |
| Achievement | Shareable card without changing core tracking | Card remains constrained and share controls stay accessible |

## Responsive validation notes

- `PagePad` was changed from a 520 px cap to a 680 px cap so desktop/web demonstrations have usable breathing room while mobile remains unchanged.
- All existing screen bodies remain scrollable where content can exceed the viewport.
- No new overflow was reported by `flutter analyze` or the widget/unit test suite.
- A real authenticated browser/device visual pass is still `BLOCKED` because no authorized Supabase demo configuration is available in this workspace.
- iOS visual/device validation remains blocked by the Windows host and lack of Xcode; see [PANDUAN_IOS_DAN_DISTRIBUSI.md](PANDUAN_IOS_DAN_DISTRIBUSI.md).

## Accessibility checklist

- Body text uses a readable 15–16 px baseline with increased line height.
- Dynamic notices have semantics labels/live-region behavior.
- Section headings are exposed as semantic headers.
- Primary and secondary controls meet the 48 px minimum height.
- Inputs expose labels and validation messages through Material form semantics.
- Color is not the only status indicator; status rows also include text and icons.
