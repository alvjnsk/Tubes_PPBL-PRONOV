<?php
return [
 'paths'=>['api/*'], 'allowed_methods'=>['GET','POST','PUT','PATCH','DELETE','OPTIONS'],
 'allowed_origins'=>array_map('trim',explode(',',env('FLOODSENSE_WEB_ORIGINS','http://localhost:8080,http://127.0.0.1:8080'))),
 'allowed_origins_patterns'=>['#^http://(localhost|127\.0\.0\.1):[0-9]{1,5}$#'],
 'allowed_headers'=>['Accept','Content-Type','Authorization'],
 'exposed_headers'=>[], 'max_age'=>600, 'supports_credentials'=>false,
];
