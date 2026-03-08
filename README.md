# WordPress Small Business Site

This repo contains:

- A local WordPress setup via Docker (`docker-compose.yml`)
- A custom theme: `wp-content/themes/small-business-theme`
- A Projects section powered by a Custom Post Type (`project`) + taxonomy (`project-type`)
- A Projects shortcode you can place in Elementor: `[sb_projects]`

## Requirements checklist (mapped)

- Custom theme files: `style.css`, `functions.php`, `index.php`, `header.php`, `footer.php`, `page.php`
- Elementor (free): build page layouts/content in Elementor; header/footer stay in theme templates
- Pages (>=5): created by `scripts/setup.ps1` (Home, About, Services, Projects, Contact)
- Contact form (free): Contact Form 7 is configured and embedded on Contact page
- Projects CPT: templates `archive-project.php`, `single-project.php`, taxonomy filter via query param
- SEO: Yoast SEO is installed; theme includes breadcrumbs hooks + JSON-LD on projects
- Accessibility/performance: semantic layout, skip link, visible focus styles, minimal JS

## Quick start (Docker)

Prereqs: Docker Desktop installed and running.

1) Start containers:

`docker compose up -d --build`

2) Run the setup script (installs WP, activates theme, installs plugins, creates pages, seeds projects):

`powershell -ExecutionPolicy Bypass -File .\\scripts\\setup.ps1 -AdminPassword "ChangeMe123!" -AdminEmail "you@example.com"`

Optional: configure Contact Form 7 reCAPTCHA v3 during setup:

`powershell -ExecutionPolicy Bypass -File .\\scripts\\setup.ps1 -AdminPassword "ChangeMe123!" -AdminEmail "you@example.com" -RecaptchaSiteKey "<SITE_KEY>" -RecaptchaSecretKey "<SECRET_KEY>"`

Note: setup skips reCAPTCHA on `localhost` by default to avoid local spam-check false negatives. To force it locally, add:

`-EnableRecaptchaOnLocalhost`

3) Open the site:

- Front-end: `http://localhost:8080`
- WP Admin: `http://localhost:8080/wp-admin`
- Local mail inbox (Mailpit): `http://localhost:8025`

If you change CPT slugs or templates, re-flush permalinks:

`docker compose run --rm wpcli rewrite flush`

## Performance note (Windows)

If the site feels slow, it is usually because bind-mounting lots of WordPress files from Windows (especially inside a OneDrive-synced folder) is slower than Docker volumes.

This repo bind-mounts only the custom theme to keep load times reasonable on Windows. Plugins/uploads live inside the Docker volume.

## Core plugins (free)

Installed automatically by `scripts/setup.ps1`:

- **Elementor** (page builder)
- **Contact Form 7** (contact form)
- **WP Armour - Honeypot Anti Spam** (basic spam protection)
- **Yoast SEO** (SEO plugin)

If you prefer alternatives, use only one contact-form plugin and one SEO plugin (do not run Yoast and Rank Math together).

## Elementor usage

- Edit each page with Elementor for layout/content (hero, columns, buttons, CTAs).
- For full-width sections, set the page template to **Full Width** (Page -> Template).
- Add the Projects grid anywhere using Elementor's **Shortcode** widget:
  - `[sb_projects]`
  - Optional: `[sb_projects type="web" posts_per_page="9"]`

## Projects section

- CPT: **Projects** (post type: `project`)
- Taxonomy: **Project Types** (`project-type`) e.g. Web, App, E-commerce
- Templates:
  - Archive: `/projects-archive/` -> `archive-project.php`
  - Single: `/projects/<slug>/` -> `single-project.php`

The archive supports filtering via query string:

- `/projects-archive/?project-type=web`

## Contact form + spam protection

The setup script configures Contact Form 7 with Name, Email, Phone (optional), Message, and required consent fields.

It also:

- uses `[_site_admin_email]` as the recipient (no hardcoded email)
- inserts the Contact Form 7 shortcode on the Contact page
- activates WP Armour honeypot protection for supported forms (including Contact Form 7)
- can configure Contact Form 7 reCAPTCHA v3 when `-RecaptchaSiteKey` and `-RecaptchaSecretKey` are supplied
- routes local outgoing mail to Mailpit (`http://localhost:8025`) for testing

Alternative: switch to Forminator and enable honeypot and/or reCAPTCHA v3 in the form settings.

## SEO notes

- Set permalinks to `/%postname%/` (the setup script does this)
- Enable XML sitemap in your SEO plugin
- Enable breadcrumbs in your SEO plugin:
  - Yoast: the theme will render them if enabled
  - Rank Math: the theme will render them if enabled
- The theme outputs JSON-LD structured data on single project pages.
