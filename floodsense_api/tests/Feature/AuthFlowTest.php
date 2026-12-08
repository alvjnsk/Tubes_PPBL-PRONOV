<?php
namespace Tests\Feature;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;
class AuthFlowTest extends TestCase {
 use RefreshDatabase;
 private function data($role='warga'):array{return ['name'=>'Akun Uji','email'=>'uji@example.com','phone'=>'081234567890','region'=>'Braga','role'=>$role,'password'=>'Contoh1234','consent'=>true];}
 public function test_registration_login_and_role_access():void{
  $r=$this->postJson('/api/auth/register',$this->data())->assertCreated()->assertJsonPath('user.role','warga');
  $token=$r->json('token');$this->withToken($token)->getJson('/api/home/admin')->assertForbidden();$this->withToken($token)->getJson('/api/home/warga')->assertOk();
  $this->withToken($token)->postJson('/api/auth/logout')->assertOk();
  // Forget the resolved guard when issuing a second request in the same test process.
  $this->app['auth']->forgetGuards();$this->withToken($token)->getJson('/api/auth/me')->assertUnauthorized();
  $this->app['auth']->forgetGuards();$this->postJson('/api/auth/login',['identifier'=>'081234567890','password'=>'Contoh1234'])->assertOk()->assertJsonPath('user.role','warga');
 }
 public function test_admin_invitation_required():void{
  config(['floodsense.admin_invite'=>'']);$this->postJson('/api/auth/register',$this->data('admin'))->assertUnprocessable()->assertJsonValidationErrors('admin_invite');
  config(['floodsense.admin_invite'=>'a-long-test-invitation']);$this->postJson('/api/auth/register',$this->data('admin')+['admin_invite'=>'a-long-test-invitation'])->assertCreated()->assertJsonPath('user.role','admin');
 }
 public function test_volunteer_and_duplicate():void{
  $this->postJson('/api/auth/register',$this->data('relawan'))->assertCreated()->assertJsonPath('user.role','relawan');$this->postJson('/api/auth/register',$this->data('relawan'))->assertUnprocessable();
 }
}
