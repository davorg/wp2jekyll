<?php

define('ABSPATH', dirname(__DIR__) . '/vendor/wordpress/');
define('WPINC', 'wp-includes');

require_once ABSPATH . WPINC . '/formatting.php';

$content = stream_get_contents(STDIN);

echo wpautop($content);
