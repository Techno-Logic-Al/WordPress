<?php

declare(strict_types=1);

$project_id = get_the_ID();
$term_names = wp_get_post_terms($project_id, 'project-type', ['fields' => 'names']);
$term_text = is_array($term_names) && !empty($term_names) ? implode(', ', $term_names) : '';

$excerpt = get_the_excerpt();
if (!is_string($excerpt) || $excerpt === '') {
    $excerpt = wp_strip_all_tags((string) get_the_content());
}

?>

<article <?php post_class('project-card'); ?>>
    <?php if (has_post_thumbnail()) : ?>
        <a class="project-card__media" href="<?php the_permalink(); ?>">
            <?php the_post_thumbnail('medium_large'); ?>
        </a>
    <?php endif; ?>

    <div class="project-card__body">
        <h2 class="project-card__title">
            <a href="<?php the_permalink(); ?>"><?php the_title(); ?></a>
        </h2>

        <?php if ($term_text !== '') : ?>
            <p class="project-card__meta project-card__meta--type"><?php echo esc_html($term_text); ?></p>
        <?php endif; ?>

        <p class="project-card__meta project-card__meta--excerpt">
            <?php echo esc_html(wp_trim_words($excerpt, 22)); ?>
        </p>

        <div class="project-card__actions">
            <a class="button" href="<?php the_permalink(); ?>">
                <?php esc_html_e('View project', 'small-business-theme'); ?>
            </a>
        </div>
    </div>
</article>
