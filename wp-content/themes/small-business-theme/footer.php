<?php

declare(strict_types=1);

?>

    </div>
</main>

<footer class="site-footer">
    <div class="container site-footer__inner">
        <a class="site-footer__brand" href="<?php echo esc_url(home_url('/')); ?>" rel="home">
            <img
                src="<?php echo esc_url(get_theme_file_uri('/assets/branding/round-favicon-tight-512.png')); ?>"
                alt="<?php echo esc_attr(get_bloginfo('name')); ?>"
                loading="lazy"
                decoding="async"
            >
            <span><?php echo esc_html(get_bloginfo('name')); ?></span>
        </a>

        <nav class="site-footer__nav" aria-label="<?php esc_attr_e('Footer navigation', 'small-business-theme'); ?>">
            <?php
            wp_nav_menu([
                'theme_location' => 'footer',
                'menu_id' => 'footer-menu',
                'menu_class' => 'footer-menu',
                'container' => false,
                'fallback_cb' => 'sbtheme_footer_menu_fallback',
            ]);
            ?>
        </nav>

        <div class="site-footer__social">
            <a
                class="site-footer__social-link site-footer__social-link--linkedin"
                href="<?php echo esc_url('https://linkedin.com/in/alastair-grandison'); ?>"
                target="_blank"
                rel="noopener noreferrer"
                aria-label="<?php esc_attr_e('Visit LinkedIn profile', 'small-business-theme'); ?>"
            ></a>
            <a
                class="site-footer__social-link site-footer__social-link--github"
                href="<?php echo esc_url('https://github.com/Techno-Logic-Al'); ?>"
                target="_blank"
                rel="noopener noreferrer"
                aria-label="<?php esc_attr_e('Visit GitHub profile', 'small-business-theme'); ?>"
            ></a>
        </div>
        <p class="site-footer__copyright">
            &copy; <?php echo esc_html((string) wp_date('Y')); ?>
            <?php echo esc_html(get_bloginfo('name')); ?>
        </p>
        <a class="site-footer__to-top" href="#top">
            <?php esc_html_e('Back to top', 'small-business-theme'); ?>
        </a>
    </div>
</footer>

<?php wp_footer(); ?>
</body>
</html>
