<?php
use App\Models\User;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Schedule;
use Illuminate\Support\Facades\Validator;
Artisan::command('floodsense:create-admin',function(){
 $data=['name'=>$this->ask('Nama admin'),'email'=>strtolower(trim((string)$this->ask('Email admin'))),'password'=>$this->secret('Kata sandi (min. 8 karakter, huruf dan angka)')];
 $v=Validator::make($data,['name'=>'required|string|max:120','email'=>'required|email|unique:users,email','password'=>'required|string|min:8|max:72|regex:/[A-Za-z]/|regex:/[0-9]/']);
 if($v->fails() || strlen((string)$data['password'])>72){$this->error($v->errors()->first()?:'Kata sandi terlalu panjang.');return 1;}
 $u=new User($data);$u->role='admin';$u->save();$this->info('Admin dibuat. Silakan login dengan email tersebut.');return 0;
})->purpose('Membuat akun admin tanpa registrasi publik');

// Modul bantuan: tawaran kedaluwarsa, cari relawan lagi, hitung ulang skor SAW.
Schedule::command('floodsense:proses-penugasan')->everyFiveMinutes()->withoutOverlapping();
