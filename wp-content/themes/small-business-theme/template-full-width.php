<?php
/**
 * Template Name: Full Width
 *
 * Minimal full-width template for Elementor (free).
 */

declare(strict_types=1);

get_header();

if (have_posts()) :
    while (have_posts()) :
        the_post();
        ?>
        </div>
        <article <?php post_class(); ?>>
            <div class="entry-content entry-content--full-width">
                <?php the_content(); ?>
            </div>
        </article>
        <div class="container">
        <?php
    endwhile;
endif;

get_footer();
