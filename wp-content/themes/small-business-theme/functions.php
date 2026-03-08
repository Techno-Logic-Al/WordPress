<?php

declare(strict_types=1);

function sbtheme_setup(): void
{
    add_theme_support('title-tag');
    add_theme_support('post-thumbnails');
    add_theme_support('menus');
    add_theme_support('html5', [
        'search-form',
        'comment-form',
        'comment-list',
        'gallery',
        'caption',
        'style',
        'script',
    ]);
    add_theme_support('custom-logo', [
        'height' => 160,
        'width' => 640,
        'flex-height' => true,
        'flex-width' => true,
    ]);
    add_theme_support('site-icon');
    add_theme_support('automatic-feed-links');

    register_nav_menus([
        'primary' => __('Primary Menu', 'small-business-theme'),
        'footer' => __('Footer Menu', 'small-business-theme'),
    ]);
}
add_action('after_setup_theme', 'sbtheme_setup');

function sbtheme_enqueue_assets(): void
{
    $theme_version = (string) wp_get_theme()->get('Version');
    $style_path = get_theme_file_path('/style.css');
    $script_path = get_theme_file_path('/main.js');
    $style_version = file_exists($style_path) ? (string) filemtime($style_path) : $theme_version;
    $script_version = file_exists($script_path) ? (string) filemtime($script_path) : $theme_version;

    wp_enqueue_style(
        'sbtheme-fonts',
        'https://fonts.googleapis.com/css2?family=Urbanist:wght@500;800&display=swap',
        [],
        null
    );

    wp_enqueue_style(
        'sbtheme-style',
        get_stylesheet_uri(),
        ['sbtheme-fonts'],
        $style_version
    );

    wp_enqueue_script(
        'sbtheme-main',
        get_theme_file_uri('/main.js'),
        [],
        $script_version,
        true
    );
}
add_action('wp_enqueue_scripts', 'sbtheme_enqueue_assets');

function sbtheme_output_fallback_favicon(): void
{
    if (has_site_icon()) {
        return;
    }

    $favicon_url = get_theme_file_uri('/assets/branding/round-favicon-tight-512.png');
    echo '<link rel="icon" href="' . esc_url($favicon_url) . '" sizes="512x512">' . "\n";
    echo '<link rel="apple-touch-icon" href="' . esc_url($favicon_url) . '">' . "\n";
}
add_action('wp_head', 'sbtheme_output_fallback_favicon', 1);

function sbtheme_defer_main_script(string $tag, string $handle, string $src): string
{
    if ($handle !== 'sbtheme-main') {
        return $tag;
    }

    return sprintf(
        '<script src="%s" defer></script>',
        esc_url($src)
    );
}
add_filter('script_loader_tag', 'sbtheme_defer_main_script', 10, 3);

function sbtheme_primary_menu_fallback(array $args): void
{
    wp_page_menu([
        'menu_id' => 'primary-menu',
        'menu_class' => 'primary-menu',
        'show_home' => true,
    ]);
}

function sbtheme_footer_menu_fallback(array $args): void
{
    wp_page_menu([
        'menu_id' => 'footer-menu',
        'menu_class' => 'footer-menu',
        'show_home' => false,
    ]);
}

function sbtheme_register_project_cpt(): void
{
    $labels = [
        'name' => __('Projects', 'small-business-theme'),
        'singular_name' => __('Project', 'small-business-theme'),
        'add_new' => __('Add New', 'small-business-theme'),
        'add_new_item' => __('Add New Project', 'small-business-theme'),
        'edit_item' => __('Edit Project', 'small-business-theme'),
        'new_item' => __('New Project', 'small-business-theme'),
        'view_item' => __('View Project', 'small-business-theme'),
        'search_items' => __('Search Projects', 'small-business-theme'),
        'not_found' => __('No projects found.', 'small-business-theme'),
        'not_found_in_trash' => __('No projects found in Trash.', 'small-business-theme'),
        'all_items' => __('All Projects', 'small-business-theme'),
        'archives' => __('Project Archives', 'small-business-theme'),
    ];

    register_post_type('project', [
        'labels' => $labels,
        'public' => true,
        'has_archive' => 'projects-archive',
        'rewrite' => [
            'slug' => 'projects',
            'with_front' => false,
        ],
        'menu_icon' => 'dashicons-portfolio',
        'supports' => [
            'title',
            'editor',
            'thumbnail',
            'excerpt',
            'custom-fields',
        ],
        'show_in_rest' => true,
    ]);

    $tax_labels = [
        'name' => __('Project Types', 'small-business-theme'),
        'singular_name' => __('Project Type', 'small-business-theme'),
        'search_items' => __('Search Project Types', 'small-business-theme'),
        'all_items' => __('All Project Types', 'small-business-theme'),
        'edit_item' => __('Edit Project Type', 'small-business-theme'),
        'update_item' => __('Update Project Type', 'small-business-theme'),
        'add_new_item' => __('Add New Project Type', 'small-business-theme'),
        'new_item_name' => __('New Project Type Name', 'small-business-theme'),
        'menu_name' => __('Project Types', 'small-business-theme'),
    ];

    register_taxonomy('project-type', ['project'], [
        'labels' => $tax_labels,
        'public' => true,
        'hierarchical' => true,
        'show_admin_column' => true,
        'rewrite' => [
            'slug' => 'project-type',
            'with_front' => false,
        ],
        'show_in_rest' => true,
    ]);
}
add_action('init', 'sbtheme_register_project_cpt');

function sbtheme_register_project_meta(): void
{
    register_post_meta('project', 'project_url', [
        'type' => 'string',
        'single' => true,
        'show_in_rest' => true,
        'sanitize_callback' => 'esc_url_raw',
        'auth_callback' => static fn (...$args): bool => current_user_can('edit_posts'),
    ]);

    register_post_meta('project', 'repo_url', [
        'type' => 'string',
        'single' => true,
        'show_in_rest' => true,
        'sanitize_callback' => 'esc_url_raw',
        'auth_callback' => static fn (...$args): bool => current_user_can('edit_posts'),
    ]);

    register_post_meta('project', 'client_name', [
        'type' => 'string',
        'single' => true,
        'show_in_rest' => true,
        'sanitize_callback' => 'sanitize_text_field',
        'auth_callback' => static fn (...$args): bool => current_user_can('edit_posts'),
    ]);

    register_post_meta('project', 'tech_stack', [
        'type' => 'string',
        'single' => true,
        'show_in_rest' => true,
        'sanitize_callback' => 'sanitize_text_field',
        'auth_callback' => static fn (...$args): bool => current_user_can('edit_posts'),
    ]);
}
add_action('init', 'sbtheme_register_project_meta');

function sbtheme_add_project_details_metabox(): void
{
    add_meta_box(
        'sbtheme_project_details',
        __('Project Details', 'small-business-theme'),
        'sbtheme_render_project_details_metabox',
        'project',
        'normal',
        'high'
    );
}
add_action('add_meta_boxes_project', 'sbtheme_add_project_details_metabox');

function sbtheme_render_project_details_metabox(\WP_Post $post): void
{
    wp_nonce_field('sbtheme_save_project_details', 'sbtheme_project_details_nonce');

    $project_url = (string) get_post_meta($post->ID, 'project_url', true);
    $repo_url = (string) get_post_meta($post->ID, 'repo_url', true);
    $client_name = (string) get_post_meta($post->ID, 'client_name', true);
    $tech_stack = (string) get_post_meta($post->ID, 'tech_stack', true);
    ?>
    <p>
        <label for="sbtheme_client_name"><strong><?php esc_html_e('Client name', 'small-business-theme'); ?></strong></label>
        <input class="widefat" type="text" id="sbtheme_client_name" name="sbtheme_client_name" value="<?php echo esc_attr($client_name); ?>">
    </p>
    <p>
        <label for="sbtheme_tech_stack"><strong><?php esc_html_e('Tech stack', 'small-business-theme'); ?></strong></label>
        <input class="widefat" type="text" id="sbtheme_tech_stack" name="sbtheme_tech_stack" value="<?php echo esc_attr($tech_stack); ?>" placeholder="<?php esc_attr_e('e.g. WordPress, Elementor, PHP, JS', 'small-business-theme'); ?>">
    </p>
    <p>
        <label for="sbtheme_project_url"><strong><?php esc_html_e('Live site URL', 'small-business-theme'); ?></strong></label>
        <input class="widefat" type="url" id="sbtheme_project_url" name="sbtheme_project_url" value="<?php echo esc_url($project_url); ?>" placeholder="https://">
    </p>
    <p>
        <label for="sbtheme_repo_url"><strong><?php esc_html_e('Repository URL (optional)', 'small-business-theme'); ?></strong></label>
        <input class="widefat" type="url" id="sbtheme_repo_url" name="sbtheme_repo_url" value="<?php echo esc_url($repo_url); ?>" placeholder="https://">
    </p>
    <?php
}

function sbtheme_save_project_details(int $post_id): void
{
    if (!isset($_POST['sbtheme_project_details_nonce'])) {
        return;
    }

    if (!wp_verify_nonce((string) $_POST['sbtheme_project_details_nonce'], 'sbtheme_save_project_details')) {
        return;
    }

    if (defined('DOING_AUTOSAVE') && DOING_AUTOSAVE) {
        return;
    }

    if (!current_user_can('edit_post', $post_id)) {
        return;
    }

    $client_name = isset($_POST['sbtheme_client_name']) ? sanitize_text_field(wp_unslash((string) $_POST['sbtheme_client_name'])) : '';
    $tech_stack = isset($_POST['sbtheme_tech_stack']) ? sanitize_text_field(wp_unslash((string) $_POST['sbtheme_tech_stack'])) : '';
    $project_url = isset($_POST['sbtheme_project_url']) ? esc_url_raw(wp_unslash((string) $_POST['sbtheme_project_url'])) : '';
    $repo_url = isset($_POST['sbtheme_repo_url']) ? esc_url_raw(wp_unslash((string) $_POST['sbtheme_repo_url'])) : '';

    update_post_meta($post_id, 'client_name', $client_name);
    update_post_meta($post_id, 'tech_stack', $tech_stack);
    update_post_meta($post_id, 'project_url', $project_url);
    update_post_meta($post_id, 'repo_url', $repo_url);
}
add_action('save_post_project', 'sbtheme_save_project_details');

function sbtheme_get_current_project_type_filter(): string
{
    if (!isset($_GET['project-type'])) {
        return '';
    }

    return sanitize_title(wp_unslash((string) $_GET['project-type']));
}

function sbtheme_project_type_filters(string $base_url, string $current_slug = ''): string
{
    $terms = get_terms([
        'taxonomy' => 'project-type',
        'hide_empty' => true,
    ]);

    if (is_wp_error($terms) || empty($terms)) {
        return '';
    }

    $items = [];

    $all_url = remove_query_arg('project-type', $base_url);
    $items[] = sprintf(
        '<li><a class="project-filter__link%s" href="%s">%s</a></li>',
        $current_slug === '' ? ' is-active' : '',
        esc_url($all_url),
        esc_html__('All', 'small-business-theme')
    );

    foreach ($terms as $term) {
        $url = add_query_arg('project-type', $term->slug, $base_url);
        $items[] = sprintf(
            '<li><a class="project-filter__link%s" href="%s">%s</a></li>',
            $current_slug === $term->slug ? ' is-active' : '',
            esc_url($url),
            esc_html($term->name)
        );
    }

    return sprintf(
        '<nav class="project-filters" aria-label="%s"><ul class="project-filters__list">%s</ul></nav>',
        esc_attr__('Filter projects by type', 'small-business-theme'),
        implode('', $items)
    );
}

function sbtheme_filter_project_archive_query(\WP_Query $query): void
{
    if (is_admin() || !$query->is_main_query()) {
        return;
    }

    if (!$query->is_post_type_archive('project')) {
        return;
    }

    $query->set('posts_per_page', 12);

    $term_slug = sbtheme_get_current_project_type_filter();
    if ($term_slug === '') {
        return;
    }

    $query->set('tax_query', [[
        'taxonomy' => 'project-type',
        'field' => 'slug',
        'terms' => $term_slug,
    ]]);
}
add_action('pre_get_posts', 'sbtheme_filter_project_archive_query');

function sbtheme_projects_shortcode(array $atts): string
{
    $atts = shortcode_atts([
        'posts_per_page' => 12,
        'type' => '',
        'show_filters' => 'true',
    ], $atts, 'sb_projects');

    $posts_per_page = (int) $atts['posts_per_page'];
    if ($posts_per_page <= 0 || $posts_per_page > 50) {
        $posts_per_page = 12;
    }

    $base_url = get_permalink();
    $current_filter = sbtheme_get_current_project_type_filter();

    $type_slug = sanitize_title((string) $atts['type']);
    $effective_filter = $type_slug !== '' ? $type_slug : $current_filter;

    $query_args = [
        'post_type' => 'project',
        'posts_per_page' => $posts_per_page,
        'no_found_rows' => true,
    ];

    if ($effective_filter !== '') {
        $query_args['tax_query'] = [[
            'taxonomy' => 'project-type',
            'field' => 'slug',
            'terms' => $effective_filter,
        ]];
    }

    $projects = new \WP_Query($query_args);

    ob_start();

    if (strtolower((string) $atts['show_filters']) === 'true') {
        echo sbtheme_project_type_filters($base_url, $effective_filter);
    }

    if ($projects->have_posts()) {
        echo '<div class="projects-grid">';
        while ($projects->have_posts()) {
            $projects->the_post();
            get_template_part('template-parts/project', 'card');
        }
        echo '</div>';
        wp_reset_postdata();
    } else {
        echo '<p>' . esc_html__('No projects found.', 'small-business-theme') . '</p>';
    }

    return (string) ob_get_clean();
}
add_shortcode('sb_projects', 'sbtheme_projects_shortcode');

function sbtheme_breadcrumbs(): string
{
    if (function_exists('yoast_breadcrumb')) {
        ob_start();
        yoast_breadcrumb('<nav class="breadcrumbs" aria-label="Breadcrumbs">', '</nav>');
        return (string) ob_get_clean();
    }

    if (function_exists('rank_math_the_breadcrumbs')) {
        ob_start();
        rank_math_the_breadcrumbs();
        return (string) ob_get_clean();
    }

    $items = [];
    $items[] = sprintf(
        '<a href="%s">%s</a>',
        esc_url(home_url('/')),
        esc_html__('Home', 'small-business-theme')
    );

    if (is_post_type_archive('project')) {
        $items[] = esc_html__('Projects', 'small-business-theme');
    } elseif (is_singular('project')) {
        $archive_link = get_post_type_archive_link('project');
        if ($archive_link) {
            $items[] = sprintf(
                '<a href="%s">%s</a>',
                esc_url($archive_link),
                esc_html__('Projects', 'small-business-theme')
            );
        }
        $items[] = esc_html(get_the_title());
    } elseif (is_page() || is_singular()) {
        $items[] = esc_html(get_the_title());
    }

    return sprintf(
        '<nav class="breadcrumbs" aria-label="%s">%s</nav>',
        esc_attr__('Breadcrumbs', 'small-business-theme'),
        implode(' &rsaquo; ', $items)
    );
}

function sbtheme_output_project_json_ld(): void
{
    if (!is_singular('project')) {
        return;
    }

    $project_id = get_queried_object_id();
    if (!$project_id) {
        return;
    }

    $project_url = (string) get_post_meta($project_id, 'project_url', true);
    $repo_url = (string) get_post_meta($project_id, 'repo_url', true);

    $same_as = array_values(array_filter([
        $project_url ? esc_url_raw($project_url) : null,
        $repo_url ? esc_url_raw($repo_url) : null,
    ]));

    $image_url = '';
    if (has_post_thumbnail($project_id)) {
        $image_url = (string) get_the_post_thumbnail_url($project_id, 'full');
    }

    $terms = get_the_terms($project_id, 'project-type');
    $keywords = [];
    if (is_array($terms)) {
        foreach ($terms as $term) {
            $keywords[] = $term->name;
        }
    }

    $data = [
        '@context' => 'https://schema.org',
        '@type' => 'CreativeWork',
        'name' => get_the_title($project_id),
        'url' => get_permalink($project_id),
        'description' => wp_strip_all_tags(get_the_excerpt($project_id)),
        'inLanguage' => get_bloginfo('language'),
        'datePublished' => get_the_date(DATE_W3C, $project_id),
        'dateModified' => get_the_modified_date(DATE_W3C, $project_id),
        'publisher' => [
            '@type' => 'Organization',
            'name' => get_bloginfo('name'),
            'url' => home_url('/'),
        ],
    ];

    if ($image_url !== '') {
        $data['image'] = $image_url;
    }

    if (!empty($same_as)) {
        $data['sameAs'] = $same_as;
    }

    if (!empty($keywords)) {
        $data['keywords'] = implode(', ', $keywords);
    }

    echo "\n" . '<script type="application/ld+json">' . wp_json_encode($data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . '</script>' . "\n";
}
add_action('wp_head', 'sbtheme_output_project_json_ld', 20);

function sbtheme_output_open_graph_meta(): void
{
    if (defined('WPSEO_VERSION') || defined('RANK_MATH_VERSION')) {
        return;
    }

    if (!is_singular() && !is_front_page()) {
        return;
    }

    $post_id = get_queried_object_id();
    if (!$post_id && !is_front_page()) {
        return;
    }

    $title = is_front_page() ? get_bloginfo('name') : (string) get_the_title($post_id);
    $url = is_front_page() ? home_url('/') : (string) get_permalink($post_id);

    $description = '';
    if (is_front_page()) {
        $description = (string) get_bloginfo('description');
    } else {
        $description = (string) get_the_excerpt($post_id);
        if ($description === '') {
            $description = wp_strip_all_tags((string) get_post_field('post_content', $post_id));
        }
    }
    $description = wp_trim_words(wp_strip_all_tags($description), 30);

    $type = is_front_page() ? 'website' : 'article';

    $image_url = '';
    if ($post_id && has_post_thumbnail($post_id)) {
        $image_url = (string) get_the_post_thumbnail_url($post_id, 'full');
    }

    echo "\n";
    echo '<meta property="og:title" content="' . esc_attr($title) . '">' . "\n";
    echo '<meta property="og:description" content="' . esc_attr($description) . '">' . "\n";
    echo '<meta property="og:url" content="' . esc_url($url) . '">' . "\n";
    echo '<meta property="og:type" content="' . esc_attr($type) . '">' . "\n";

    if ($image_url !== '') {
        echo '<meta property="og:image" content="' . esc_url($image_url) . '">' . "\n";
    }

    $twitter_card = $image_url !== '' ? 'summary_large_image' : 'summary';
    echo '<meta name="twitter:card" content="' . esc_attr($twitter_card) . '">' . "\n";
    echo '<meta name="twitter:title" content="' . esc_attr($title) . '">' . "\n";
    echo '<meta name="twitter:description" content="' . esc_attr($description) . '">' . "\n";
    if ($image_url !== '') {
        echo '<meta name="twitter:image" content="' . esc_url($image_url) . '">' . "\n";
    }
}
add_action('wp_head', 'sbtheme_output_open_graph_meta', 5);
