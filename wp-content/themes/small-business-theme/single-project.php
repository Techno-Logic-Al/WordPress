<?php

declare(strict_types=1);

get_header();

if (have_posts()) :
    while (have_posts()) :
        the_post();

        $project_id = get_the_ID();
        $client_name = (string) get_post_meta($project_id, 'client_name', true);
        $tech_stack = (string) get_post_meta($project_id, 'tech_stack', true);
        $project_url = (string) get_post_meta($project_id, 'project_url', true);
        $repo_url = (string) get_post_meta($project_id, 'repo_url', true);

        echo sbtheme_breadcrumbs();
        ?>

        <article <?php post_class(); ?>>
            <header>
                <h1 class="page-title"><?php the_title(); ?></h1>
            </header>

            <?php if (has_post_thumbnail()) : ?>
                <figure>
                    <?php the_post_thumbnail('large'); ?>
                </figure>
            <?php endif; ?>

            <dl>
                <?php if ($client_name !== '') : ?>
                    <dt><?php esc_html_e('Client', 'small-business-theme'); ?></dt>
                    <dd><?php echo esc_html($client_name); ?></dd>
                <?php endif; ?>

                <?php if ($tech_stack !== '') : ?>
                    <dt><?php esc_html_e('Tech stack', 'small-business-theme'); ?></dt>
                    <dd><?php echo esc_html($tech_stack); ?></dd>
                <?php endif; ?>

                <?php
                $term_list = get_the_term_list($project_id, 'project-type', '', ', ');
                if (is_string($term_list) && $term_list !== '') :
                    ?>
                    <dt><?php esc_html_e('Type', 'small-business-theme'); ?></dt>
                    <dd><?php echo $term_list; ?></dd>
                <?php endif; ?>
            </dl>

            <p>
                <?php if ($project_url !== '') : ?>
                    <a class="button" href="<?php echo esc_url($project_url); ?>" target="_blank" rel="noopener noreferrer">
                        <?php esc_html_e('View live site', 'small-business-theme'); ?>
                    </a>
                <?php endif; ?>

                <?php if ($repo_url !== '') : ?>
                    <a class="button" href="<?php echo esc_url($repo_url); ?>" target="_blank" rel="noopener noreferrer">
                        <?php esc_html_e('View repository', 'small-business-theme'); ?>
                    </a>
                <?php endif; ?>
            </p>

            <div class="entry-content">
                <?php the_content(); ?>
            </div>

            <?php
            $archive_link = get_post_type_archive_link('project');
            if ($archive_link) :
                ?>
                <p>
                    <a href="<?php echo esc_url($archive_link); ?>">
                        <?php esc_html_e('Back to all projects', 'small-business-theme'); ?>
                    </a>
                </p>
            <?php endif; ?>
        </article>
        <?php
    endwhile;
endif;

get_footer();

