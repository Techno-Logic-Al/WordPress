<?php

declare(strict_types=1);

?><!doctype html>
<html <?php language_attributes(); ?>>
<head>
    <meta charset="<?php bloginfo('charset'); ?>">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <?php wp_head(); ?>
</head>

<body id="top" <?php body_class(); ?>>
<?php wp_body_open(); ?>

<a class="skip-link screen-reader-text" href="#main">
    <?php esc_html_e('Skip to content', 'small-business-theme'); ?>
</a>

<header class="site-header">
    <div class="container site-header__inner">
        <div class="site-branding">
            <div class="site-branding__logo">
                <?php
                $custom_logo_html = get_custom_logo();
                $has_custom_logo = is_string($custom_logo_html) && $custom_logo_html !== '';
                ?>
                <?php if ($has_custom_logo) : ?>
                    <?php echo $custom_logo_html; ?>
                <?php else : ?>
                    <a class="custom-logo-link custom-logo-link--fallback" href="<?php echo esc_url(home_url('/')); ?>" rel="home">
                        <img src="<?php echo esc_url(get_theme_file_uri('/assets/branding/logo-header-tight.png')); ?>" alt="<?php echo esc_attr(get_bloginfo('name')); ?>">
                    </a>
                <?php endif; ?>
            </div>

            <div class="site-branding__text">
                <p class="site-title">
                    <a href="<?php echo esc_url(home_url('/')); ?>">
                        <?php bloginfo('name'); ?>
                    </a>
                </p>

                <?php if (get_bloginfo('description')) : ?>
                    <p class="site-description"><?php bloginfo('description'); ?></p>
                <?php endif; ?>
            </div>
        </div>

        <nav class="primary-nav" aria-label="<?php esc_attr_e('Primary navigation', 'small-business-theme'); ?>">
            <button class="nav-toggle" type="button" aria-controls="primary-menu" aria-expanded="false">
                <span class="screen-reader-text"><?php esc_html_e('Toggle menu', 'small-business-theme'); ?></span>
                <span aria-hidden="true"><?php esc_html_e('Menu', 'small-business-theme'); ?></span>
            </button>

            <?php
            wp_nav_menu([
                'theme_location' => 'primary',
                'menu_id' => 'primary-menu',
                'menu_class' => 'primary-menu',
                'container' => false,
                'fallback_cb' => 'sbtheme_primary_menu_fallback',
            ]);
            ?>
        </nav>
    </div>
</header>

<main id="main" class="site-main" tabindex="-1">
    <div class="container">
