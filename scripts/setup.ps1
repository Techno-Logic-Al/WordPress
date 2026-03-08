param(
  [string]$SiteUrl = "http://localhost:8080",
  [string]$SiteTitle = "Techno-Logic-Al Web Studio",
  [string]$AdminUser = "admin",
  [Parameter(Mandatory = $true)]
  [string]$AdminPassword,
  [Parameter(Mandatory = $true)]
  [string]$AdminEmail,
  [string]$RecaptchaSiteKey = "",
  [string]$RecaptchaSecretKey = "",
  [switch]$EnableRecaptchaOnLocalhost
)

$ErrorActionPreference = "Stop"

function Invoke-Wp {
  param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$WpArgs
  )

  $hasUrl = $false
  foreach ($arg in $WpArgs) {
    if ($arg -eq "--url" -or $arg -like "--url=*") {
      $hasUrl = $true
      break
    }
  }
  if (-not $hasUrl -and $SiteUrl) {
    $WpArgs = @("--url=$SiteUrl") + $WpArgs
  }

  & docker compose run --rm wpcli @WpArgs
  if ($LASTEXITCODE -ne 0) {
    throw ("WP-CLI failed: wp " + ($WpArgs -join " "))
  }
}

function Get-TrimmedText {
  param([object]$Value)

  if ($null -eq $Value) {
    return ""
  }

  if ($Value -is [string]) {
    return $Value.Trim()
  }

  if ($Value -is [array]) {
    return ($Value -join "`n").Trim()
  }

  return ([string]$Value).Trim()
}

function Get-PostIdBySlug {
  param(
    [Parameter(Mandatory = $true)]
    [string]$PostType,
    [Parameter(Mandatory = $true)]
    [string]$Slug
  )

  $idsText = Get-TrimmedText (Invoke-Wp post list --post_type=$PostType --name=$Slug --field=ID --format=ids)
  if (-not $idsText) {
    return 0
  }

  $first = ($idsText -split "\\s+")[0]
  if (-not $first) {
    return 0
  }

  return [int]$first
}

function Ensure-Page {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Title,
    [Parameter(Mandatory = $true)]
    [string]$Slug,
    [Parameter(Mandatory = $true)]
    [string]$Content
  )

  $existingId = Get-PostIdBySlug -PostType "page" -Slug $Slug
  if ($existingId -ne 0) {
    Invoke-Wp post update $existingId "--post_title=$Title" "--post_content=$Content" --post_status=publish | Out-Null
    return $existingId
  }

  return [int] (Get-TrimmedText (Invoke-Wp post create --post_type=page --post_title=$Title --post_name=$Slug --post_status=publish --post_content=$Content --porcelain))
}

function Ensure-Project {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Title,
    [Parameter(Mandatory = $true)]
    [string]$Slug,
    [Parameter(Mandatory = $true)]
    [string]$Excerpt,
    [Parameter(Mandatory = $true)]
    [string]$Content
  )

  $existingId = Get-PostIdBySlug -PostType "project" -Slug $Slug
  if ($existingId -ne 0) {
    Invoke-Wp post update $existingId "--post_title=$Title" "--post_excerpt=$Excerpt" "--post_content=$Content" --post_status=publish | Out-Null
    return $existingId
  }

  return [int] (Get-TrimmedText (Invoke-Wp post create --post_type=project --post_title=$Title --post_name=$Slug --post_status=publish --post_excerpt=$Excerpt --post_content=$Content --porcelain))
}

function Ensure-Term {
  param(
    [Parameter(Mandatory = $true)]
    [string]$Taxonomy,
    [Parameter(Mandatory = $true)]
    [string]$Name,
    [Parameter(Mandatory = $true)]
    [string]$Slug
  )

  $termIds = Get-TrimmedText (Invoke-Wp term list $Taxonomy --slug=$Slug --field=term_id --format=ids)
  if ($termIds) {
    return
  }

  Invoke-Wp term create $Taxonomy $Name --slug=$Slug | Out-Null
}

function Ensure-Menu {
  param(
    [Parameter(Mandatory = $true)]
    [string]$MenuName,
    [Parameter(Mandatory = $true)]
    [string]$Location,
    [Parameter(Mandatory = $true)]
    [int[]]$PostIds
  )

  $menusJson = Get-TrimmedText (Invoke-Wp menu list --format=json)
  $menus = @()
  if ($menusJson) {
    $menus = $menusJson | ConvertFrom-Json
  }

  $menuExists = $false
  foreach ($menu in $menus) {
    if ($menu.name -eq $MenuName) {
      $menuExists = $true
      break
    }
  }

  if (-not $menuExists) {
    Invoke-Wp menu create $MenuName | Out-Null
  }

  Invoke-Wp menu location assign $MenuName $Location | Out-Null

  $itemsJson = Get-TrimmedText (Invoke-Wp menu item list $MenuName '--fields=db_id,object_id,object,type,title,position' --format=json)
  $items = @()
  if ($itemsJson) {
    $items = $itemsJson | ConvertFrom-Json
  }

  # Remove duplicate menu entries for the same page (common after re-running setup).
  $duplicatesToDelete = @()
  foreach ($postId in $PostIds) {
    $matches = @(
      $items | Where-Object {
        $_.type -eq 'post_type' -and $_.object -eq 'page' -and [int] $_.object_id -eq $postId
      }
    )

    if ($matches.Count -gt 1) {
      $duplicatesToDelete += ($matches | Select-Object -Skip 1 | ForEach-Object { [int] $_.db_id })
    }
  }

  if ($duplicatesToDelete.Count -gt 0) {
    Invoke-Wp menu item delete @duplicatesToDelete | Out-Null
    $itemsJson = Get-TrimmedText (Invoke-Wp menu item list $MenuName '--fields=db_id,object_id,object,type,title,position' --format=json)
    $items = @()
    if ($itemsJson) {
      $items = $itemsJson | ConvertFrom-Json
    }
  }

  # Ensure the required pages exist in the menu and are ordered consistently.
  $menuItemIdByPostId = @{}
  foreach ($postId in $PostIds) {
    $match = $items | Where-Object {
      $_.type -eq 'post_type' -and $_.object -eq 'page' -and [int] $_.object_id -eq $postId
    } | Select-Object -First 1

    if ($null -ne $match) {
      $menuItemIdByPostId[$postId] = [int] $match.db_id
      continue
    }

    $newId = [int] (Get-TrimmedText (Invoke-Wp menu item add-post $MenuName $postId --porcelain))
    $menuItemIdByPostId[$postId] = $newId
  }

  $position = 1
  foreach ($postId in $PostIds) {
    Invoke-Wp menu item update $menuItemIdByPostId[$postId] --position=$position | Out-Null
    $position++
  }
}

function Get-FeaturedImageId {
  param(
    [Parameter(Mandatory = $true)]
    [int]$PostId
  )

  $metaJson = Get-TrimmedText (Invoke-Wp post meta list $PostId --format=json)
  if (-not $metaJson) {
    return 0
  }

  $metaRows = $metaJson | ConvertFrom-Json
  foreach ($row in $metaRows) {
    if ($row.meta_key -eq "_thumbnail_id" -and $row.meta_value) {
      $val = [string] $row.meta_value
      if ($val -match "^[0-9]+$") {
        return [int] $val
      }
      return 0
    }
  }

  return 0
}

function Test-AttachmentFileExists {
  param(
    [Parameter(Mandatory = $true)]
    [int]$AttachmentId
  )

  if ($AttachmentId -le 0) {
    return $false
  }

  $existsText = Get-TrimmedText (Invoke-Wp eval "echo (file_exists(get_attached_file($AttachmentId)) ? '1' : '0');")
  return ($existsText -eq "1")
}

function Ensure-FeaturedImage {
  param(
    [Parameter(Mandatory = $true)]
    [int]$PostId,
    [Parameter(Mandatory = $true)]
    [string]$ImageUrl,
    [Parameter(Mandatory = $true)]
    [string]$Title
  )

  $thumbId = Get-FeaturedImageId -PostId $PostId
  if ($thumbId -ne 0 -and (Test-AttachmentFileExists -AttachmentId $thumbId)) {
    return
  }

  try {
    Invoke-Wp media import $ImageUrl --post_id=$PostId --featured_image --title=$Title | Out-Null
  } catch {
    Write-Warning ("Could not import featured image for post ID {0} from {1}. Continuing without a featured image." -f $PostId, $ImageUrl)
  }
}

function Get-AttachmentIdByFileName {
  param(
    [Parameter(Mandatory = $true)]
    [string]$FileName
  )

  if ([string]::IsNullOrWhiteSpace($FileName)) {
    return 0
  }

  $fileStem = [System.IO.Path]::GetFileNameWithoutExtension($FileName)
  if ([string]::IsNullOrWhiteSpace($fileStem)) {
    return 0
  }

  $idsText = Get-TrimmedText (Invoke-Wp post list --post_type=attachment --meta_key=_wp_attached_file --meta_value=$fileStem --meta_compare=LIKE --orderby=ID --order=DESC --field=ID --format=ids)
  if (-not $idsText) {
    return 0
  }

  $firstId = ($idsText -split "\\s+")[0]
  if ($firstId -match "^[0-9]+$") {
    return [int]$firstId
  }

  return 0
}

function Ensure-BrandAssetAttachment {
  param(
    [Parameter(Mandatory = $true)]
    [string]$ContainerPath,
    [Parameter(Mandatory = $true)]
    [string]$Title,
    [string]$AltText = ""
  )

  if ([string]::IsNullOrWhiteSpace($ContainerPath)) {
    return 0
  }

  $escapedPath = $ContainerPath.Replace("'", "\\'")
  $existsText = Get-TrimmedText (Invoke-Wp eval "echo file_exists('$escapedPath') ? '1' : '0';")
  if ($existsText -ne "1") {
    Write-Warning ("Brand asset file missing in container: " + $ContainerPath)
    return 0
  }

  $fileName = [System.IO.Path]::GetFileName($ContainerPath)
  $attachmentId = Get-AttachmentIdByFileName -FileName $fileName

  if ($attachmentId -eq 0) {
    $importedIdText = Get-TrimmedText (Invoke-Wp media import $ContainerPath "--title=$Title" --porcelain)
    if ($importedIdText -match "^[0-9]+$") {
      $attachmentId = [int]$importedIdText
    } else {
      Write-Warning ("Could not import brand asset: " + $ContainerPath)
      return 0
    }
  }

  if ($attachmentId -gt 0 -and -not [string]::IsNullOrWhiteSpace($AltText)) {
    Invoke-Wp post meta update $attachmentId _wp_attachment_image_alt $AltText | Out-Null
  }

  return $attachmentId
}

function Ensure-ThemeBrandingAssets {
  $logoPath = "/var/www/html/wp-content/themes/small-business-theme/assets/branding/logo-header-tight.png"
  $faviconPath = "/var/www/html/wp-content/themes/small-business-theme/assets/branding/round-favicon-tight-512.png"

  try {
    $logoId = Ensure-BrandAssetAttachment -ContainerPath $logoPath -Title "Techno-Logic-Al header logo tight" -AltText "Techno-Logic-Al Web Studio logo"
    if ($logoId -gt 0) {
      Invoke-Wp eval "set_theme_mod('custom_logo', $logoId);" | Out-Null
    }

    $faviconId = Ensure-BrandAssetAttachment -ContainerPath $faviconPath -Title "Techno-Logic-Al favicon tight" -AltText "Techno-Logic-Al favicon"
    if ($faviconId -gt 0) {
      Invoke-Wp option update site_icon $faviconId | Out-Null
    }
  } catch {
    Write-Warning "Could not fully apply theme branding assets; continuing."
  }
}

function Ensure-ContactForm7 {
  $formIdsText = Get-TrimmedText (Invoke-Wp post list --post_type=wpcf7_contact_form --posts_per_page=1 --orderby=ID --order=ASC --field=ID --format=ids)
  if (-not $formIdsText) {
    Write-Warning "No Contact Form 7 form found; skipping CF7 configuration."
    return 0
  }

  $formId = [int] (($formIdsText -split "\\s+")[0])

  $formMarkup = "<label>Name`n    [text* your-name autocomplete:name] </label>`n`n<label>Email`n    [email* your-email autocomplete:email] </label>`n`n<label>Phone (optional)`n    [tel your-phone autocomplete:tel] </label>`n`n<label>Message`n    [textarea* your-message] </label>`n`n[acceptance consent]I consent to this website storing my submitted information so that Techno-Logic-Al Web Studio can respond.[/acceptance]`n`n[submit Send]"
  $mailBody = "From: [your-name] <[your-email]>`nPhone: [your-phone]`n`nMessage:`n[your-message]`n`nConsent: [consent]`n`n--`nSent from [_site_title] ([_site_url])."

  Invoke-Wp post meta update $formId _form "$formMarkup" | Out-Null
  Invoke-Wp post meta patch update $formId _mail recipient "[_site_admin_email]" | Out-Null
  Invoke-Wp post meta patch update $formId _mail sender "[_site_title] <[_site_admin_email]>" | Out-Null
  Invoke-Wp post meta patch update $formId _mail subject "New website enquiry from [your-name]" | Out-Null
  Invoke-Wp post meta patch update $formId _mail body "$mailBody" | Out-Null
  Invoke-Wp post meta patch update $formId _mail additional_headers "Reply-To: [your-email]" | Out-Null
  Invoke-Wp post meta patch update $formId _mail_2 active 0 | Out-Null
  Invoke-Wp post meta patch update $formId _messages mail_sent_ok "Thanks - your message has been sent. I will reply soon." | Out-Null
  Invoke-Wp post meta patch update $formId _messages spam "Spam-protection check failed. Please refresh and try again." | Out-Null

  return $formId
}

function Ensure-ContactForm7Recaptcha {
  param(
    [string]$SiteKey,
    [string]$SecretKey,
    [string]$TargetSiteUrl,
    [switch]$AllowLocalhost
  )

  $targetHost = ""
  try {
    if (-not [string]::IsNullOrWhiteSpace($TargetSiteUrl)) {
      $targetHost = ([System.Uri]$TargetSiteUrl).Host.ToLowerInvariant()
    }
  } catch {
    $targetHost = ""
  }

  if (($targetHost -eq "localhost" -or $targetHost -eq "127.0.0.1") -and -not $AllowLocalhost) {
    try {
      Invoke-Wp option patch delete wpcf7 recaptcha | Out-Null
    } catch {
      # Ignore when recaptcha key path does not already exist.
    }
    Write-Host "reCAPTCHA v3 skipped for localhost/127.0.0.1 (use -EnableRecaptchaOnLocalhost to force)."
    return $false
  }

  if ([string]::IsNullOrWhiteSpace($SiteKey) -or [string]::IsNullOrWhiteSpace($SecretKey)) {
    Write-Host "reCAPTCHA v3 not configured (no keys supplied)."
    return $false
  }

  try {
    Invoke-Wp option patch delete wpcf7 recaptcha | Out-Null
  } catch {
    # Ignore when recaptcha key path does not already exist.
  }

  Invoke-Wp option patch insert wpcf7 recaptcha "{}" --format=json | Out-Null
  Invoke-Wp option patch insert wpcf7 recaptcha $SiteKey $SecretKey | Out-Null
  Write-Host "reCAPTCHA v3 configured for Contact Form 7."

  return $true
}

function Ensure-ContactPageFormShortcode {
  param(
    [Parameter(Mandatory = $true)]
    [int]$PageId,
    [Parameter(Mandatory = $true)]
    [int]$FormId
  )

  if ($PageId -le 0 -or $FormId -le 0) {
    return
  }

  $shortcode = "[contact-form-7 id='$FormId']"
  $content = Get-TrimmedText (Invoke-Wp post get $PageId --field=post_content)
  if (-not $content) {
    return
  }

  if ($content -match "\[contact-form-7[^\]]*\]") {
    $updatedContent = [regex]::Replace($content, "\[contact-form-7[^\]]*\]", $shortcode)
  } else {
    $updatedContent = $content.TrimEnd() + "`n`n" + $shortcode
  }

  Invoke-Wp post update $PageId "--post_content=$updatedContent" --post_status=publish | Out-Null
}

function Ensure-ElementorPagePolish {
  param(
    [Parameter(Mandatory = $true)]
    [int]$PageId
  )

  if ($PageId -le 0) {
    return
  }

  $pageSettingsEval = @"
update_post_meta($PageId, '_elementor_edit_mode', 'builder');
update_post_meta($PageId, '_elementor_template_type', 'wp-page');
update_post_meta($PageId, '_elementor_page_settings', array(
  'hide_title' => 'yes',
  'page_layout' => 'default',
  'content_width' => 'full'
));
"@

  Invoke-Wp eval $pageSettingsEval | Out-Null
}

function Ensure-ElementorGlobalPolish {
  try {
    Invoke-Wp option update elementor_disable_color_schemes yes | Out-Null
    Invoke-Wp option update elementor_disable_typography_schemes yes | Out-Null
    Invoke-Wp option update elementor_container_width 1180 | Out-Null
    Invoke-Wp option update elementor_space_between_widgets 20 | Out-Null
    Invoke-Wp elementor flush_css | Out-Null
  } catch {
    Write-Warning "Could not fully apply Elementor global polish; continuing."
  }
}

function Set-ElementorPageLayout {
  param(
    [Parameter(Mandatory = $true)]
    [int]$PageId,
    [Parameter(Mandatory = $true)]
    [string]$FileName,
    [hashtable]$Replacements = @{}
  )

  if ($PageId -le 0 -or [string]::IsNullOrWhiteSpace($FileName)) {
    return
  }

  $layoutPath = Join-Path (Join-Path $PSScriptRoot "elementor-layouts") $FileName
  if (-not (Test-Path $layoutPath)) {
    throw ("Missing Elementor layout file: " + $layoutPath)
  }

  $layoutJson = Get-Content -Raw -Path $layoutPath
  foreach ($key in $Replacements.Keys) {
    $layoutJson = $layoutJson.Replace($key, [string]$Replacements[$key])
  }

  try {
    $null = $layoutJson | ConvertFrom-Json
  } catch {
    throw ("Invalid JSON in Elementor layout file: " + $layoutPath)
  }

  $layoutBase64 = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($layoutJson))
  $setLayoutEval = "`$decoded = base64_decode('$layoutBase64'); update_post_meta($PageId, '_elementor_data', wp_slash(`$decoded)); update_post_meta($PageId, '_elementor_version', defined('ELEMENTOR_VERSION') ? ELEMENTOR_VERSION : '3.35.6');"

  Invoke-Wp eval $setLayoutEval | Out-Null
}

Write-Host "Starting containers..."
& docker compose up -d
if ($LASTEXITCODE -ne 0) {
  throw "docker compose up failed"
}

Write-Host "Waiting for WordPress to boot..."
Start-Sleep -Seconds 10

& docker compose run --rm wpcli --url=$SiteUrl core is-installed | Out-Null
$isInstalled = ($LASTEXITCODE -eq 0)

if (-not $isInstalled) {
  Write-Host "Installing WordPress..."
  Invoke-Wp core install --url=$SiteUrl --title=$SiteTitle --admin_user=$AdminUser --admin_password=$AdminPassword --admin_email=$AdminEmail --skip-email
} else {
  Write-Host "WordPress already installed; skipping core install."
}

Write-Host "Activating theme..."
Invoke-Wp theme activate small-business-theme

Write-Host "Setting permalinks..."
Invoke-Wp option update permalink_structure "/%postname%/"
Invoke-Wp rewrite flush

Write-Host "Installing core plugins (Elementor + Contact Form 7 + WP Armour Honeypot + Yoast SEO)..."
Invoke-Wp plugin install elementor contact-form-7 honeypot wordpress-seo --activate

Write-Host "Configuring Contact Form 7..."
$contactFormId = Ensure-ContactForm7
Ensure-ContactForm7Recaptcha -SiteKey $RecaptchaSiteKey -SecretKey $RecaptchaSecretKey -TargetSiteUrl $SiteUrl -AllowLocalhost:$EnableRecaptchaOnLocalhost | Out-Null
Ensure-ElementorGlobalPolish

Write-Host "Applying site identity..."
Invoke-Wp option update blogname $SiteTitle
Invoke-Wp option update blogdescription "Innovative websites, SEO foundations, and ongoing support for small businesses."
Invoke-Wp option update admin_email $AdminEmail
Ensure-ThemeBrandingAssets

Write-Host "Creating pages..."
$homeContent = @"
<section class='tl-section tl-hero-stage tl-hero-video' aria-label='Techno-Logic-Al Web Studio showreel'>
  <video class='tl-hero-video__media' autoplay loop playsinline preload='auto'>
    <source src='/wp-content/themes/small-business-theme/assets/media/hero-loop.mp4' type='video/mp4'>
  </video>
  <div class='tl-hero-video__controls'>
    <button class='tl-hero-video__play' type='button' aria-pressed='true' aria-label='Pause video'>⏸</button>
    <button class='tl-hero-video__sound' type='button' aria-pressed='false' aria-label='Enable video sound'>🔊</button>
  </div>
</section>

<section class='tl-section tl-section--tight'>
  <div class='tl-shell'>
    <h1 class='tl-heading'>Creative websites built to win trust and enquiries.</h1>
    <p class='tl-lead'>Techno-Logic-Al Web Studio blends modern design, clean engineering, and practical SEO so small businesses can stand out with confidence.</p>
    <div class='tl-cta-row'>
      <a class='tl-btn' href='/projects/'>Explore project work</a>
      <a class='tl-btn tl-btn--ghost' href='/contact/'>Start a project conversation</a>
    </div>
  </div>
</section>

<section class='tl-section tl-section--alt'>
  <div class='tl-shell tl-split'>
    <div>
      <p class='tl-kicker'>What You Get</p>
      <h2 class='tl-subheading'>A conversion-focused structure, not just a visual refresh.</h2>
      <p>Every build is mapped to business outcomes: clear positioning, clean user journeys, and strong call-to-action rhythm across every key page.</p>
      <ul class='tl-chip-list'>
        <li class='tl-chip'>Custom WordPress theme</li>
        <li class='tl-chip'>Elementor editing workflow</li>
        <li class='tl-chip'>Technical SEO foundations</li>
        <li class='tl-chip'>Accessibility-conscious design</li>
      </ul>
    </div>
    <div class='tl-stat-grid'>
      <article class='tl-stat'><span class='tl-stat__value'>5+ core pages</span><span class='tl-stat__label'>Structured for conversion</span></article>
      <article class='tl-stat'><span class='tl-stat__value'>6 sample projects</span><span class='tl-stat__label'>Portfolio-ready case studies</span></article>
      <article class='tl-stat'><span class='tl-stat__value'>SEO + schema</span><span class='tl-stat__label'>Ready for indexing and sharing</span></article>
    </div>
  </div>
</section>

<section class='tl-section'>
  <div class='tl-shell'>
    <p class='tl-kicker'>Core Delivery Areas</p>
    <h2 class='tl-subheading'>Portfolio-grade structure across content, UX, and technical setup.</h2>
    <div class='tl-cards'>
      <article class='tl-card'><h3>Brand-forward visual direction</h3><p>Layouts use high-contrast typography, clean spacing systems, and directional CTAs to showcase capability fast.</p></article>
      <article class='tl-card'><h3>Technical foundations</h3><p>Custom theme architecture, CPT-driven project content, and maintainable page structures support long-term iteration.</p></article>
      <article class='tl-card'><h3>Growth-ready execution</h3><p>Metadata, schema output, and performant media handling establish the baseline for organic discovery and lead capture.</p></article>
    </div>
  </div>
</section>

<section class='tl-band'>
  <div class='tl-band__inner'>
    <p><strong>Need a serious website for your portfolio or business?</strong> Let's plan a build that is both creative and conversion-focused.</p>
    <a class='tl-btn' href='/contact/'>Book a consultation</a>
  </div>
</section>
"@

$aboutContent = @"
<section class='tl-section tl-section--tight'>
  <div class='tl-shell'>
    <p class='tl-kicker'>About</p>
    <h1 class='tl-heading'>I help businesses turn unclear websites into high-performing digital assets.</h1>
    <p class='tl-lead'>I am Alastair Grandison, founder of Techno-Logic-Al Web Studio.<br>My approach combines strategic messaging, modern layout systems,<br>and solid WordPress engineering.</p>
  </div>
</section>

<section class='tl-section tl-section--alt'>
  <div class='tl-shell tl-split'>
    <div>
      <h2 class='tl-subheading'>How projects are delivered</h2>
      <ol class='tl-timeline'>
        <li><strong>Discover</strong>Audience, offer, goals, and conversion objectives are defined clearly.</li>
        <li><strong>Structure</strong>Page architecture, section hierarchy, and CTA rhythm are planned before visual styling.</li>
        <li><strong>Build</strong>Pages are implemented in WordPress + Elementor with reusable patterns and custom styling.</li>
        <li><strong>Refine</strong>Accessibility, performance, and SEO checks are completed before handover.</li>
      </ol>
    </div>
    <div>
      <h2 class='tl-subheading'>Principles</h2>
      <div class='tl-cards'>
        <article class='tl-card'><h3>Clarity first</h3><p>Every page answers what you do, who you help, and what action the visitor should take next.</p></article>
        <article class='tl-card'><h3>Creative with purpose</h3><p>Visual style is used to support trust and differentiation, not distract from the message.</p></article>
        <article class='tl-card'><h3>Maintainable systems</h3><p>Content updates stay straightforward for non-technical users after launch.</p></article>
      </div>
    </div>
  </div>
</section>

<section class='tl-band'>
  <div class='tl-band__inner'>
    <p><strong>Want this level of structure on your own site?</strong> I can scope a practical roadmap and timeline.</p>
    <a class='tl-btn tl-btn--ghost' href='/contact/'>Discuss your project</a>
  </div>
</section>
"@

$servicesContent = @"
<section class='tl-section tl-section--tight'>
  <div class='tl-shell'>
    <p class='tl-kicker'>Services</p>
    <h1 class='tl-heading'>Flexible website services for ambitious small businesses.</h1>
    <p class='tl-lead'>Choose a focused engagement or combine services into a full build-and-growth package.</p>
  </div>
</section>

<section class='tl-section tl-section--alt'>
  <div class='tl-shell tl-service-grid'>
    <article class='tl-service-card'>
      <h2>Website Design + Build</h2>
      <p>Custom brochure or portfolio websites with responsive layouts and clean Elementor editing.</p>
      <ul>
        <li>Information architecture and wireframe logic</li>
        <li>Brand-aligned visual system and components</li>
        <li>Mobile, tablet, and desktop optimisation</li>
      </ul>
    </article>
    <article class='tl-service-card'>
      <h2>SEO Foundation Setup</h2>
      <p>Technical and on-page essentials configured for visibility and clean indexing.</p>
      <ul>
        <li>Metadata templates and heading hierarchy checks</li>
        <li>Schema markup and social sharing metadata</li>
        <li>Sitemap and crawl-friendly permalink setup</li>
      </ul>
    </article>
    <article class='tl-service-card'>
      <h2>Support + Optimisation</h2>
      <p>Post-launch improvements to conversion flow, performance, and content quality.</p>
      <ul>
        <li>Landing page refinement and CTA testing</li>
        <li>Content and feature updates</li>
        <li>Technical troubleshooting and QA</li>
      </ul>
    </article>
  </div>
</section>

<section class='tl-band'>
  <div class='tl-band__inner'>
    <p><strong>Need a quote tailored to your goals?</strong> Share your scope and timeline and I will outline the best route.</p>
    <a class='tl-btn' href='/contact/'>Request a quote</a>
  </div>
</section>
"@

$projectsContent = @"
<section class='tl-section tl-section--tight'>
  <div class='tl-shell'>
    <p class='tl-kicker'>Projects</p>
    <h1 class='tl-heading'>Selected work built for visibility, clarity, and conversion.</h1>
    <p class='tl-lead'>Each project below includes practical outcomes, delivery approach, and implementation details across Web, App, and E-commerce categories.</p>
  </div>
</section>

<section class='tl-section tl-section--alt'>
  <div class='tl-shell'>
    [sb_projects]
  </div>
</section>

<section class='tl-band'>
  <div class='tl-band__inner'>
    <p><strong>Have a similar brief in mind?</strong> I can design and build a custom solution around your goals.</p>
    <a class='tl-btn tl-btn--ghost' href='/contact/'>Start your project</a>
  </div>
</section>
"@

$contactContent = @"
<section class='tl-section tl-section--tight'>
  <div class='tl-shell'>
    <p class='tl-kicker'>Contact</p>
    <h1 class='tl-heading'>Let's build something that looks sharp and performs.</h1>
    <p class='tl-lead'>Share your goals, timeline, and current site challenges. I will reply with the most practical next steps.</p>
  </div>
</section>

<section class='tl-section tl-section--alt'>
  <div class='tl-shell tl-contact-grid'>
    <aside class='tl-contact-panel'>
      <h2 class='tl-subheading'>Direct details</h2>
      <ul class='tl-contact-list'>
        <li><strong>Email:</strong> <a href='mailto:alastairgrandison@rocketmail.com'>alastairgrandison@rocketmail.com</a></li>
        <li><strong>Phone:</strong> <a href='tel:+447941233159'>07941 233159</a></li>
        <li><strong>Address:</strong> 11 Brandon Road, Weeting, Brandon, Suffolk IP27 0FA</li>
      </ul>
      <hr class='tl-divider'>
      <h3>Profiles</h3>
      <ul class='tl-social-list'>
        <li><a href='https://github.com/Techno-Logic-Al' target='_blank' rel='noopener noreferrer'>github.com/Techno-Logic-Al</a></li>
        <li><a href='https://linkedin.com/in/alastair-grandison' target='_blank' rel='noopener noreferrer'>linkedin.com/in/alastair-grandison</a></li>
      </ul>
    </aside>
    <div class='tl-contact-panel'>
      <h2 class='tl-subheading'>Send a message</h2>
      <p class='tl-muted'>Use the form below and include your website URL if you already have one.</p>
      [contact-form-7 id='0']
    </div>
  </div>
</section>
"@

$homeId = Ensure-Page -Title "Home" -Slug "home" -Content $homeContent
$aboutId = Ensure-Page -Title "About" -Slug "about" -Content $aboutContent
$servicesId = Ensure-Page -Title "Services" -Slug "services" -Content $servicesContent
$projectsPageId = Ensure-Page -Title "Projects" -Slug "projects" -Content $projectsContent
$contactId = Ensure-Page -Title "Contact" -Slug "contact" -Content $contactContent

Invoke-Wp post meta update $homeId _wp_page_template template-full-width.php | Out-Null
Invoke-Wp post meta update $aboutId _wp_page_template template-full-width.php | Out-Null
Invoke-Wp post meta update $servicesId _wp_page_template template-full-width.php | Out-Null
Invoke-Wp post meta update $projectsPageId _wp_page_template template-full-width.php | Out-Null
Invoke-Wp post meta update $contactId _wp_page_template template-full-width.php | Out-Null

Ensure-ElementorPagePolish -PageId $homeId
Ensure-ElementorPagePolish -PageId $aboutId
Ensure-ElementorPagePolish -PageId $servicesId
Ensure-ElementorPagePolish -PageId $projectsPageId
Ensure-ElementorPagePolish -PageId $contactId

$contactFormLayoutId = "0"
if ($contactFormId -gt 0) {
  $contactFormLayoutId = [string]$contactFormId
}

Set-ElementorPageLayout -PageId $homeId -FileName "home.json"
Set-ElementorPageLayout -PageId $aboutId -FileName "about.json"
Set-ElementorPageLayout -PageId $servicesId -FileName "services.json"
Set-ElementorPageLayout -PageId $projectsPageId -FileName "projects.json"
Set-ElementorPageLayout -PageId $contactId -FileName "contact.json" -Replacements @{ "__CF7_ID__" = $contactFormLayoutId }

Invoke-Wp elementor flush_css | Out-Null

Ensure-ContactPageFormShortcode -PageId $contactId -FormId $contactFormId

Write-Host "Setting front page..."
Invoke-Wp option update show_on_front "page"
Invoke-Wp option update page_on_front $homeId

Write-Host "Creating menus..."
Ensure-Menu -MenuName "Primary Menu" -Location "primary" -PostIds @($homeId, $aboutId, $servicesId, $projectsPageId, $contactId)
Ensure-Menu -MenuName "Footer Menu" -Location "footer" -PostIds @($homeId, $aboutId, $servicesId, $projectsPageId, $contactId)

Write-Host "Creating project types..."
Ensure-Term -Taxonomy "project-type" -Name "Web" -Slug "web"
Ensure-Term -Taxonomy "project-type" -Name "App" -Slug "app"
Ensure-Term -Taxonomy "project-type" -Name "E-commerce" -Slug "ecommerce"

Write-Host "Seeding sample projects (6)..."
$projectImagesBasePath = "/var/www/html/wp-content/themes/small-business-theme/assets/projects"
$p1 = Ensure-Project -Title "Suffolk Heating and Plumbing Redesign" -Slug "greenway-plumbing-website" -Excerpt "Lead-focused website redesign for a local plumbing and heating company." -Content "<h2>Project Overview</h2><p>The client needed a clearer services structure and stronger enquiry calls to action to increase quote requests.</p><h3>Features Delivered</h3><ul><li>Service-led homepage layout with direct CTA buttons</li><li>Improved contact journey across every service page</li><li>Local SEO content structure for Suffolk search intent</li></ul>"
Invoke-Wp post meta update $p1 client_name "Suffolk Heating and Plumbing"
Invoke-Wp post meta update $p1 tech_stack "WordPress, Elementor, PHP, SEO"
Invoke-Wp post meta update $p1 project_url "https://example.com/suffolk-heating-plumbing"
Invoke-Wp post meta update $p1 repo_url "https://github.com/Techno-Logic-Al"
Invoke-Wp post term set $p1 project-type web
Ensure-FeaturedImage -PostId $p1 -ImageUrl ($projectImagesBasePath + "/project-1-plumbing-suffolk.png") -Title "Suffolk Heating and Plumbing Redesign"

$p2 = Ensure-Project -Title "Independent Cafe Launch Site" -Slug "cafe-landing-page" -Excerpt "Conversion-focused launch site for a new independent cafe brand." -Content "<h2>Project Overview</h2><p>This site was designed to build awareness before launch and drive in-store visits from local search and social traffic.</p><h3>Features Delivered</h3><ul><li>Mobile-first landing page structure</li><li>Menu highlights and opening-hours modules</li><li>Optimised visual hierarchy for key conversion points</li></ul>"
Invoke-Wp post meta update $p2 client_name "Riverside Coffee House"
Invoke-Wp post meta update $p2 tech_stack "WordPress, Elementor, JS"
Invoke-Wp post meta update $p2 project_url "https://example.com/independent-cafe-launch"
Invoke-Wp post meta update $p2 repo_url "https://github.com/Techno-Logic-Al"
Invoke-Wp post term set $p2 project-type web
Ensure-FeaturedImage -PostId $p2 -ImageUrl ($projectImagesBasePath + "/project-2-cafe.jpg") -Title "Independent Cafe Launch Site"

$p3 = Ensure-Project -Title "Clinic Appointment Booking Prototype" -Slug "appointment-booking-prototype" -Excerpt "Booking flow prototype for a private clinic service website." -Content "<h2>Project Overview</h2><p>The objective was to simplify appointment bookings and reduce abandonment on mobile devices.</p><h3>Features Delivered</h3><ul><li>Step-by-step booking page structure</li><li>Clear form field grouping and validation cues</li><li>Accessibility-focused content and interaction patterns</li></ul>"
Invoke-Wp post meta update $p3 client_name "Weeting Health Clinic"
Invoke-Wp post meta update $p3 tech_stack "WordPress, UX Prototyping, Elementor"
Invoke-Wp post meta update $p3 project_url "https://example.com/clinic-booking-prototype"
Invoke-Wp post meta update $p3 repo_url "https://github.com/Techno-Logic-Al"
Invoke-Wp post term set $p3 project-type app
Ensure-FeaturedImage -PostId $p3 -ImageUrl ($projectImagesBasePath + "/project-3-clinic.jpg") -Title "Clinic Appointment Booking Prototype"

$p4 = Ensure-Project -Title "Creative Studio Portfolio Refresh" -Slug "portfolio-refresh" -Excerpt "Portfolio restructure and content redesign for a creative studio." -Content "<h2>Project Overview</h2><p>The previous portfolio lacked hierarchy and clear case-study narratives. The refresh focused on credibility and conversion.</p><h3>Features Delivered</h3><ul><li>New project index and detail page structure</li><li>Improved typography and spacing system</li><li>Consistent case-study storytelling format</li></ul>"
Invoke-Wp post meta update $p4 client_name "Mason Creative Studio"
Invoke-Wp post meta update $p4 tech_stack "WordPress, Elementor, Content Strategy"
Invoke-Wp post meta update $p4 project_url "https://example.com/creative-portfolio-refresh"
Invoke-Wp post meta update $p4 repo_url "https://github.com/Techno-Logic-Al"
Invoke-Wp post term set $p4 project-type web
Ensure-FeaturedImage -PostId $p4 -ImageUrl ($projectImagesBasePath + "/project-4-creative-studio.png") -Title "Creative Studio Portfolio Refresh"

$p5 = Ensure-Project -Title "Boutique E-commerce Starter Build" -Slug "online-store-setup" -Excerpt "Starter e-commerce build for a boutique lifestyle retailer." -Content "<h2>Project Overview</h2><p>The client required a simple online storefront to validate product demand and support social campaign traffic.</p><h3>Features Delivered</h3><ul><li>Category-led product browsing experience</li><li>Trust and policy blocks to improve checkout confidence</li><li>Performance-aware media setup for faster product pages</li></ul>"
Invoke-Wp post meta update $p5 client_name "Oak and Ember Boutique"
Invoke-Wp post meta update $p5 tech_stack "WordPress, WooCommerce-ready architecture, Elementor"
Invoke-Wp post meta update $p5 project_url "https://example.com/boutique-ecommerce-starter"
Invoke-Wp post meta update $p5 repo_url "https://github.com/Techno-Logic-Al"
Invoke-Wp post term set $p5 project-type ecommerce
Ensure-FeaturedImage -PostId $p5 -ImageUrl ($projectImagesBasePath + "/project-5-ecommerce.jpg") -Title "Boutique E-commerce Starter Build"

$p6 = Ensure-Project -Title "SaaS Product Launch Microsite" -Slug "product-launch-microsite" -Excerpt "Launch campaign microsite for a B2B SaaS feature release." -Content "<h2>Project Overview</h2><p>The microsite was built to support a short launch window with focused messaging and lead-capture CTAs.</p><h3>Features Delivered</h3><ul><li>Campaign-specific landing architecture</li><li>Benefit-driven content modules and social proof blocks</li><li>Clear conversion flow from feature value to enquiry</li></ul>"
Invoke-Wp post meta update $p6 client_name "NexaFlow Systems"
Invoke-Wp post meta update $p6 tech_stack "WordPress, Elementor, JavaScript, CRO"
Invoke-Wp post meta update $p6 project_url "https://example.com/saas-launch-microsite"
Invoke-Wp post meta update $p6 repo_url "https://github.com/Techno-Logic-Al"
Invoke-Wp post term set $p6 project-type app
Ensure-FeaturedImage -PostId $p6 -ImageUrl ($projectImagesBasePath + "/project-6-saas.jpg") -Title "SaaS Product Launch Microsite"

Write-Host "Done."
Write-Host ("Site: " + $SiteUrl)
Write-Host ("Admin: " + $SiteUrl.TrimEnd('/') + "/wp-admin")
