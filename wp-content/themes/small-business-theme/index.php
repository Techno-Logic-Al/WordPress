<?php

declare(strict_types=1);

get_header();

if (have_posts()) :
    while (have_posts()) :
        the_post();
        ?>
        <article <?php post_class(); ?>>
            <header>
                <h1 class="page-title">
                    <a href="<?php the_permalink(); ?>"><?php the_title(); ?></a>
                </h1>
            </header>
            <div class="entry-content">
                <?php the_content(); ?>
            </div>
        </article>
        <?php
    endwhile;

    the_posts_pagination();
else :
    ?>
    <p><?php esc_html_e('Nothing found.', 'small-business-theme'); ?></p>
    <?php
endif;

get_footer();

