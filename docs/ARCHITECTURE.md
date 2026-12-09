<!-- generated-by: gsd-doc-writer -->
# Architecture

## System Overview

Bookmarks is a personal information dashboard built as a Rails 8.1 monolith. Authenticated users manage bookmarks (tree-structured URLs with folders via `acts_as_tree`), RSS/Atom feeds, todos, notes, a monthly calendar, Mastodon account timeline previews, and X (Twitter) timeline previews, all displayed on a configurable portal page composed of widget-style gadgets arranged in resizable columns. Clicks on feed, X, and Mastodon gadget links are recorded as `VisitedLink` rows (URL plus optional title, source, and originating gadget). When reading history is enabled, entries can also be liked, and both visits and likes are listed on a paginated reading-history page. Guests see a landing page at `/`. Data is stored in MySQL; external API communication is handled by two plain-Ruby service objects (`MastodonClient`, `XClient`) using Faraday, and feed fetching uses `Daddy::HttpClient` with Feedjira. The architectural style is a classic layered Rails MVC monolith with a gadget composition system on top.

## Component Diagram

```mermaid
graph TD
    Browser -->|HTTP| Router[config/routes.rb]
    Router --> Auth[Authentication Layer\nDevise + OmniAuth + 2FA TOTP]
    Router --> Controllers[Application Controllers]
    Controllers --> WC[WelcomeController\ndashboard entry point]
    Controllers --> BC[BookmarksController]
    Controllers --> FC[FeedsController]
    Controllers --> TC[TodosController]
    Controllers --> NC[NotesController]
    Controllers --> MAC[MastodonAccountsController]
    Controllers --> XAC[XAccountsController]
    Controllers --> PC[PreferencesController]
    Controllers --> CALENRC[CalendarsController]
    Controllers --> PAGESRC[PagesController\nprivacy / terms]
    Controllers --> OAUTHRC[OauthIdentitiesController]
    Controllers --> VLC[VisitedLinksController]
    Controllers --> FAHC[FeedArticleHistoriesController]
    Controllers --> AdminC[Admin::UsersController\nAdmin::XApiUsagesController]
    WC --> Portal[Portal model\ngadget assembly + column layout]
    Portal --> Gadgets[Gadget objects\nBookmarkGadget / TodoGadget /\nCalendarGadget / Feed /\nMastodonAccount / XAccount]
    Portal --> PL[PortalLayout\nordered position persistence]
    Portal --> Pref[Preference\ngadget visibility + UI settings]
    Gadgets --> DB[(MySQL\nutf8mb4)]
    Gadgets --> Svc[Service layer]
    Svc --> MC[MastodonClient\napp/services/]
    Svc --> XC[XClient\napp/services/]
    VLC --> VL[VisitedLink\nurl + title + source + liked_at]
    FAHC --> VL
    VL --> DB
    MC -->|Mastodon REST API| MastodonAPI[Mastodon instances]
    XC -->|X API v2| TwitterAPI[api.twitter.com]
    Auth --> DB
    Controllers --> DB
```

## Data Flow

A typical authenticated dashboard request follows this path:

1. The browser sends `GET /` to the Rails router which dispatches to `WelcomeController#index`.
2. `ApplicationController` runs `before_action :authenticate_user!` (Devise). `WelcomeController#index` skips this via `skip_before_action` and instead checks `user_signed_in?` internally, returning early for guests. If 2FA is enabled the session must already hold a completed OTP challenge — `otp_user_id` is deleted after `Users::TwoFactorAuthenticationController#verify` succeeds.
3. The `Localization` around-action resolves the active locale from (in priority order): `?locale=` query param, saved `Preference#locale`, guest session, or `Accept-Language` header.
4. `WelcomeController#index` loads `current_user.portals.first` which retrieves the user's default `Portal`.
5. The `Portal` model calls the private `get_gadgets` method, which reads `Preference` flags (`use_bookmark?`, `use_todo?`, `use_calendar?`) and collects active `Feed`, `MastodonAccount`, and selected `XAccount` rows. `BookmarkGadget`, `TodoGadget`, `CalendarGadget`, and `Feed` expose `gadget_id` plus `entries`; `MastodonAccount` and `XAccount` expose `gadget_id` (and a title) and load timeline items later via their `show` actions.
6. `Portal#portal_columns` distributes gadgets into 3 or 4 columns according to `PortalLayout` rows ordered by `column_no, display_order`. Gadgets without saved layout rows are placed via round-robin `unshift` into columns.
7. The view renders gadget shells. Feed, calendar, Mastodon, and X gadgets register with `portalLazy` (`app/assets/javascripts/portal_lazy.js`): on desktop they XHR immediately; on viewports `max-width: 767px` they load when that column becomes active. `GET /feeds/:id` parses the remote feed with `Daddy::HttpClient` + Feedjira; `GET /mastodon_accounts/:id` and `GET /x_accounts/:id` call `MastodonClient` / `XClient`; `GET /calendars/get_gadget` returns the calendar fragment. Those `show` actions preload link state for the current gadget's entry URLs only (`assign_visited_urls` in `FeedsController`, `MastodonAccountsController`, and `XAccountsController`, which call `ApplicationController#assign_entry_link_states`). This sets `@visited_urls` and `@liked_urls`, so `ApplicationHelper#visited_link_class` can add `link--visited` and `entry_like_button_classes` can mark liked entries. Each entry renders through `common/_history_gadget_entry`, which shows the like button only when `use_feed_article_histories` is on.
8. Notes live on `GET /notes` when `Preference#use_note?` is on (404 otherwise), server-rendered like the reading-history page. Legacy `/?tab=notes` redirects to `/notes`.
9. Clicks on feed, X, and Mastodon gadget links (not bookmark or todo gadgets) POST to `/visited_links`. `visited_links.js` sends `url` plus `title`, `source` (`feed`, `x`, or `mastodon`), and the clicked gadget's `gadget_id`; `VisitedLinksController#create` calls `VisitedLink.record!`, which upserts on `(user_id, url)` and stores title/source/`gadget_id` only for those history sources. The `gadget_id` is kept only if it matches the source's pattern and the referenced `Feed`/`XAccount`/`MastodonAccount` belongs to the user. A re-visit keeps an existing `liked_at`. If the page has no `meta[name="bookmarks-session-active"]` (the session has expired) or the POST fails, `visited_links.js` queues the payload in `localStorage` (`bookmarksPendingVisitedLinks`) and replays it on the next page load with an active session.
10. The like button (`common/_entry_like_button`) POSTs to `/visited_links/toggle_like`. `VisitedLink.toggle_like!` sets or clears `liked_at` (creating the row if needed) and the controller returns the new state in the `X-Entry-Liked` header.
11. Feed, X, and Mastodon gadget headers open an inline settings dialog (`feeds/_settings_dialog`, `x_accounts/_settings_dialog`, `mastodon_accounts/_settings_dialog`, driven by `gadget_header_settings.js`). The form submits via rails-ujs, the controller's XHR `update` returns `head :ok`, and the gadget body is re-fetched. For feeds, the saved title is applied to the header immediately, without waiting for the RSS reload.
12. Portal column state is saved asynchronously via `POST /welcome/save_state` (XHR) whenever the user reorders gadgets, updating `PortalLayout` rows inside a transaction.

When `Preference#use_feed_article_histories?` is on, the header (Modern/Classic themes) or drawer menu (Simple theme) links to `GET /feed_article_histories`. `FeedArticleHistoriesController#index` returns 404 if the flag is off; otherwise it pages `VisitedLink.feed_history_for(current_user)` (rows whose `source` is `feed`, `x`, or `mastodon`, newest `visited_at` first) with Kaminari, and resolves gadget names via `VisitedLink.gadget_titles_for`. `?liked=1` narrows the list to `liked_only` rows, and the pager is shown above and below the list. Each row renders a like toggle, the stored title (falling back to the URL), a source icon, the link, the originating gadget's name (or a "removed" label if the gadget no longer exists), and a `visited_at` timestamp.

Todos are listed in two places with intentionally different orderings. The `/todos` page (`TodosController#index`) always sorts by `updated_at` descending (ties broken by `id` descending), whichever filter (`not_done`, `done`, `all`) is selected, so recently changed or completed tasks come first. The portal's todo gadget (`Portal#get_gadgets` → `TodoGadget`) shows only not-done todos sorted by `priority`, then `title`, because titles usually begin with a date and the gadget serves as the upcoming-task list. Keep the two orderings separate.

For OAuth sign-in: browser → OmniAuth provider redirect → `Users::OmniauthCallbacksController#<provider>` → `User.from_omniauth` (find or create) → Devise `sign_in_and_redirect` → root path.

For 2FA sign-in: Devise `Users::SessionsController` validates password → stores `otp_user_id` in session → redirects to `Users::TwoFactorAuthenticationController#show` → user submits TOTP code → `user.validate_and_consume_otp!` → full Devise sign-in → root path.

For 2FA setup: authenticated user visits `Users::TwoFactorSetupController#show` → scans QR code → submits TOTP via `#enable` → `Preference#use_two_factor_authentication` is set; disable via `#disable`.

## Key Abstractions

| Abstraction | File | Description |
|---|---|---|
| `Gadget` | `app/models/concerns/gadget.rb` | Concern that defines the dashboard widget interface: `gadget_id`, `entries`, `visible?`. Only `BookmarkGadget` includes this concern. Other gadget objects (`TodoGadget`, `CalendarGadget`, `Feed`, `MastodonAccount`, `XAccount`) implement a duck-typed subset (`gadget_id`, and `entries` where the object itself holds the list). |
| `Bookmark` | `app/models/bookmark.rb` | User-scoped URL or folder node. Uses `acts_as_tree` for hierarchical folders (`url` blank) and bookmark files (`url` present). Included in `Crud::ByUser`. |
| `Crud::ByUser` | `app/models/crud/by_user.rb` | Module adding `readable_by?`, `updatable_by?`, `deletable_by?` for user-scoped ownership. Included by `Bookmark`, `Feed`, `Note`, `Todo`, `MastodonAccount`, `XAccount`. |
| `Localization` | `app/controllers/concerns/localization.rb` | Controller concern that wraps each action in `I18n.with_locale` using a multi-source locale resolution chain (params → preference → guest session → `Accept-Language`). |
| `Portal` | `app/models/portal.rb` | Assembles the set of active gadget objects from user data and `Preference` flags, then distributes them into ordered columns using `PortalLayout` records. Central coordinator of the dashboard. |
| `PortalLayout` | `app/models/portal_layout.rb` | Persists `column_no` and `display_order` for each `gadget_id` per user. Updated by `Portal#update_layout` (called from `WelcomeController#save_state`) on drag-and-drop or column reorder. |
| `Preference` | `app/models/preference.rb` | Per-user settings: active gadgets (`use_bookmark`, `use_todo`, `use_calendar`, `use_note`), reading history (`use_feed_article_histories`), theme, font size, locale, portal column count (3 or 4), column widths (JSON array summing to 100), and link behaviour flags. |
| `VisitedLink` | `app/models/visited_link.rb` | Per-user upsert of visited URLs on unique `(user_id, url)` with fragment-stripped URLs. `liked_at` marks liked entries (`toggle_like!`, `liked_only`, `link_state_for`). History sources `feed`, `x`, and `mastodon` also store `title`, `source`, and the originating `gadget_id` (e.g. `feed_3`); `feed_history_for` powers the reading-history page and `gadget_titles_for` maps stored gadget IDs to current gadget titles. Legacy rows without `source` can be backfilled via `backfill_history_sources!` (migration `20260921140000`). Written by `VisitedLinksController#create` via `record!`. |
| `MastodonClient` | `app/services/mastodon_client.rb` | Plain-Ruby Faraday client for the public Mastodon REST API (read-only, no OAuth). Looks up an account via `/api/v1/accounts/lookup` then fetches recent statuses. Returns `{ success:, items: }` result hashes. |
| `XClient` | `app/services/x_client.rb` | Plain-Ruby Faraday client for the X API v2. Authenticates with the user's OAuth 2.0 Bearer token against `api.twitter.com` and refreshes tokens via `api.x.com`. Exposes `fetch_following`, `fetch_recent_tweets`, and `lookup_user_by_username`. |
| `OauthIdentity` | `app/models/oauth_identity.rb` | Joins a `User` to one or more OAuth provider identities (google\_oauth2, twitter2, facebook, mastodon). Upserted via `OauthIdentity.upsert_for!`. Disconnect is guarded: the last authentication method cannot be removed. |
| `XApiCall` | `app/models/x_api_call.rb` | Append-only audit log of every X API call (endpoint, success flag, error code, rate-limit remaining). Exposed to admins via `Admin::XApiUsagesController`. |

## Directory Structure Rationale

```
app/
  controllers/
    admin/           # User list + hard-purge; X API usage report (admin-only)
    users/           # Devise overrides: sessions, OmniAuth callbacks, 2FA sign-in/setup,
                     # email registration, Mastodon instance selection, account deletion
    concerns/        # Localization (locale resolution), TwitterLinkRequirement
  models/
    concerns/        # Gadget interface concern; shared model-level mixins
    crud/            # Crud::ByUser — user-scoped ownership methods
  services/          # External HTTP clients: MastodonClient, XClient (Faraday)
                     # Input normalizers: MastodonHandleNormalizer, MastodonInstanceNormalizer
  views/
    welcome/         # Portal/dashboard view and all gadget partials
    feed_article_histories/  # Paginated reading-history page (all / liked filter)
    notes/           # Standalone /notes page
    admin/           # Admin-only views
    devise/          # Devise sign-in (sessions/new) and registration (registrations/new)
    users/           # 2FA, email registration, Mastodon instance, account deletion
  helpers/           # ApplicationHelper: changelog entries, visited-link CSS class
  channels/
    application_cable/ # ActionCable base Connection (no custom channels active)
  jobs/              # ApplicationJob base (no background jobs currently defined)
  mailers/           # ApplicationMailer base (Devise manages its own mailers)
  assets/            # Sprockets JS/CSS; themes under stylesheets/themes/;
                     # visited_links.js records gadget-link clicks and likes;
                     # gadget_header_settings.js drives gadget settings dialogs;
                     # portal_lazy.js defers column XHRs on mobile;
                     # preferences_sections.js switches /preferences sections
                     # from the left nav (URL hash, e.g. #portal)
config/
  routes.rb          # All routes; guards model loading for dad:setup tasks
  application.rb     # AR Encryption keys, timezone (Tokyo), i18n (ja default, ja+en)
  initializers/      # Devise configuration, OmniAuth provider registration, Kaminari
  app_config.yml     # OmniAuth client IDs/secrets and other app-level config
  environments/      # Per-environment overrides (development, test, production)
lib/
  bookmarks/
    version.rb       # Bookmarks::Version.display — RELEASE_TAG, else git describe
                     # in development/test, else "unknown"
  omniauth/
    strategies/      # Custom Mastodon OAuth2 strategy with dynamic instance
                     # registration and per-request app credential lookup
db/
  schema.rb          # Authoritative MySQL schema (utf8mb4); version 2026_11_24_120000
features/            # Cucumber E2E feature files (run via bundle exec rake dad:test)
test/                # Minitest unit and integration tests
```

The `app/services/` layer isolates most external HTTP calls and input normalization behind plain Ruby objects. `BookmarksController#fetch_title` is an exception: it instantiates Faraday and GETs the submitted URL to extract an HTML title. Gadget value objects (`BookmarkGadget`, `TodoGadget`, `CalendarGadget`) are not ActiveRecord models — they wrap database query results for portal rendering without adding persistence. Only `BookmarkGadget` includes the `Gadget` concern; `TodoGadget` and `CalendarGadget` define their interface methods directly. Feed, Mastodon, and X gadgets render a loading shell on the portal and fill it via XHR so remote fetches stay off the initial dashboard request. `VisitedLink` is the shared store for both the `link--visited` CSS class on those gadget lists and the optional reading-history page. The Mastodon OAuth strategy lives in `lib/` rather than a gem because it requires dynamic per-request Mastodon instance registration, which differs from the static client configuration used by standard OmniAuth strategies.

## Related Docs

- [Getting Started](GETTING-STARTED.md)
- [Development](DEVELOPMENT.md)
- [Configuration](CONFIGURATION.md)
- [API Routes](API.md)
- [Testing](TESTING.md)
