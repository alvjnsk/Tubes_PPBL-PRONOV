<?php
return [
 'admin_invite'=>env('FLOODSENSE_ADMIN_INVITE',''),
 'regions'=>['Braga','Cikapundung','Bojongsoang','Dayeuhkolot','Baleendah','Wilayah lainnya'],
 // Akun admin awal untuk AdminSeeder.
 'seed_admin_email'=>env('FS_ADMIN_EMAIL'),
 'seed_admin_password'=>env('FS_ADMIN_PASSWORD'),
];
