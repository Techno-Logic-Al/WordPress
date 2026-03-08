<?php

declare(strict_types=1);

get_header();

echo sbtheme_breadcrumbs();

?>

<header>
    <h1 class="page-title"><?php esc_html_e('Projects', 'small-business-theme'); ?></h1>
</header>

<?php
$archive_link = get_post_type_archive_link('project') ?: home_url('/');
$current_filter = sbtheme_get_current_project_type_filter();
echo sbtheme_project_type_filters($archive_link, $current_filter);

if (have_posts()) :
    echo '<div class="projects-grid">';
    while (have_posts()) :
        the_post();
        get_template_part('template-parts/project', 'card');
    endwhile;
    echo '</div>';

    the_posts_pagination([
        'mid_size' => 1,
    ]);
else :
    ?>
    <p><?php esc_html_e('No projects found.', 'small-business-theme'); ?></p>
    <?php
endif;

get_footer();

