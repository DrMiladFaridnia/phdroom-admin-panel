# PHD-001: public homepage and CMS coverage

Audit source: Forgejo Main snapshots checked out on 2026-12-31. The public
renderer is `phdroom-portal/PhdRoom-Share.html`; its contract is
`website/phdroom_home_schema.json` in baharneko-api. The Main registry had
106 fields. This branch adds 21 validated fields, bringing the proposed total
to 127. Public plans and summary metrics continue to use the existing
subscription endpoints.

## Component coverage

| Public component | CMS fields / API | Editing and preview behavior | Boundary |
| --- | --- | --- | --- |
| Document metadata | `seo.title`, `seo.description` | Existing controls; real preview applies draft title and meta | No new SEO fields |
| Brand and header | `brand.image`, `nav.home`, `nav.features`, `nav.tour`, `nav.plans`, `nav.faq`, `nav.login`, `nav.admin` | Existing logo/text controls; mapped visible pieces are clickable | Existing login destinations remain fixed |
| Hero carousel | `hero.N.label`, `hero.N.title1`, `hero.N.title2`, `hero.N.description`, `hero.N.image`, `hero.N.accent`, N=0..4; `hero.order`, `hero.animation.mode`, `hero.interval_ms`, `hero.transition` | Existing five slots can be reordered; hidden/restored from the visible carousel; owner can pause/autoplay, set a safe 3–30 second interval, choose cinematic/fade transition, and set each slide's accent color | The renderer/API model supports at most five existing slots; it does not create new CMS records beyond that model |
| Hero CTAs | `hero.start`, `hero.start.url`, `hero.watch`, `hero.watch.url` | Labels and internal target anchors are editable; preview link-test mode lets the owner try them | Targets are restricted to known same-page anchors |
| Features/demo | `features.title.first`, `features.title.second`, `features.kicker`, `features.description`, `features.demo`, `features.demo.url` | Existing controls; click selection and immediate draft preview | Simulator content and animation remain the existing demo |
| Metrics | `metrics.caption`, `metrics.mode`, `metrics.fallback.enrollments`, `metrics.fallback.meetings`, `metrics.fallback.courses`, `metrics.fallback.institutions`; live source `/api/v1/subscriptions/public/summary/` | Owner sees active mode and source; configured fallback values show when live values are invalid/unavailable | Defaults are zero and used only as labeled fallback, never represented as live data |
| Platform tour | Heading `tour.title.first`, `tour.title.second`, `tour.kicker`, `tour.tip`; five records of `tour.N.title`, `description`, `short`, `desktop_image`, `mobile_image`; `tour.order` | Existing slots can be reordered, hidden, and restored; preview uses the same ordered visible choices/screenshots | At most five existing records; no new record beyond the model |
| Plans/comparison | `plans.title.first`, `plans.title.second`, `plans.kicker`, `plans.caption`, `plans.compare`; public catalog endpoint | Headings and explanatory copy remain editable; preview uses current catalog rendering | Plan items, prices, purchase CTA, source, and purchase flow are unchanged |
| FAQ | `faq.title.first`, `faq.title.second`, `faq.kicker`, `faq.N.question`, `faq.N.answer`, N=1..5; `faq.order` | Existing question/answer slots can be reordered, hidden, and restored in preview | At most five existing records; no new record beyond the model |
| Closing section/footer | `gate.title.first`, `gate.title.second`, `gate.kicker`, `gate.description`, `gate.cta`, `gate.cta.url`, `gate.image`, `footer.label`, `footer.top`, `footer.top.url` | Existing image/text controls; safe CTA target and preview link test | Only approved internal anchors are accepted |
| Login/APK dialog | `login.title`, `login.description`, `login.client`, `login.admin`, `login.client.unavailable`, `login.client.download`, `login.admin.unavailable`, `login.admin.download` | Existing controls remain; APK links continue to come from the release manifest | Authentication and manifest destinations remain fixed |

## Field inventory

| Group | Count |
| --- | ---: |
| Metadata and header | 10 |
| Button labels and safe destinations | 10 |
| Hero slide content, order, animation, transition, and accent controls | 34 |
| Features/demo | 4 |
| Metrics caption, mode, and four fallback values | 6 |
| Tour heading, five records, and order control | 30 |
| Plan headings | 5 |
| FAQ heading, five pairs, and order control | 14 |
| Closing/footer | 6 |
| Login and APK dialog | 8 |
| **Total** | **127** |

## Preview protocol and compatibility

The Admin embeds the existing public renderer. For local use the portal must be
served on loopback port 18108 or supplied through
`PHDROOM_HOMEPAGE_PREVIEW_URL`; hosted Admin defaults to `https://phdroom.ir/`.
Draft fields travel from the owner's editor browser to the iframe and are never
written by the renderer. The iframe accepts editor messages only for HTTPS
`admin.phdroom.ir` or an HTTP loopback origin; the parent checks both the
iframe window and exact renderer origin. CTA values are limited by both client
and server validation to internal anchors.

The API accepts one to five unique hero, tour, and FAQ slot identifiers in order, validates accent colors and transition modes, and merges new defaults into legacy drafts and published snapshots when
reading, saving, publishing, or rolling back. It validates a nonempty unique subset/order of the five existing slide slots,
metric mode and nonnegative integer fallback values, the CTA target allowlist,
and animation interval/mode. No database migration is needed because the existing
content is stored as JSON.

Focused checks run: portal bridge/revision, order subset, default reset, metric
race/fallback, and public-path Node checks; inline JavaScript syntax check;
schema JSON/count check; API validator checks for valid/invalid hero/tour/FAQ subsets,
CTA targets, colors, transitions, and metric values; Python AST parsing. The
Flutter preview adapter analysis passed. Full editor analysis could not verify
imports and dependent code because the local Flutter cache lacks Dio and
image_picker. Django tests could not start because Django is not installed in
the available Python environment. No dependencies were installed. Owner/staff permission
tests, save/publish/history round-trip, local integrated browser checks and
owner visual acceptance across viewport sizes remain unverified. No production
behavior is claimed.
