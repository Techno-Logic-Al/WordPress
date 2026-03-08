<?php
$form_id = 5;
$form = (string) get_post_meta($form_id, '_form', true);
if ($form === '') {
    WP_CLI::error('No CF7 _form content found.');
}
$updated = str_replace(' so Techno-Logic-Al Web Studio can respond.', ' so that Techno-Logic-Al Web Studio can respond.', $form);
if ($updated === $form) {
    WP_CLI::success('No change needed; wording already updated.');
    return;
}
update_post_meta($form_id, '_form', $updated);
WP_CLI::success('Updated CF7 consent grammar.');
