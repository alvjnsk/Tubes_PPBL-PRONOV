<?php
namespace App\Modules\Core;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
class AuthController {
 private function phone(string $value): string {
  $n=preg_replace('/[^0-9]/','',$value);
  if(str_starts_with($n,'0')) $n='62'.substr($n,1);
  elseif(str_starts_with($n,'8')) $n='62'.$n;
  return '+'.$n;
 }
 private function profile(User $u): array { return $u->only(['id','name','email','phone','region','role']); }
 private function session(User $u, int $status=200) {
  return response()->json(['user'=>$this->profile($u),'token'=>$u->createToken('floodsense',['*'],now()->addHours(12))->plainTextToken],$status);
 }
 public function register(Request $r) {
  $r->validate(['name'=>'required|string|max:120','email'=>'required|string|email|max:255','phone'=>'required|string|max:30|regex:/^[+0-9 ()-]+$/','region'=>['required',Rule::in(config('floodsense.regions'))], 'role'=>'required|in:warga,relawan,admin','password'=>'required|string|min:8|max:72|regex:/[A-Za-z]/|regex:/[0-9]/','consent'=>'accepted','admin_invite'=>'nullable|string|max:200']);
  $r->merge(['email'=>strtolower(trim($r->email)), 'phone'=>$this->phone($r->phone)]);
  $d=$r->validate(['email'=>'unique:users,email','phone'=>'regex:/^\\+628[0-9]{7,11}$/|unique:users,phone']);
  if($r->role==='admin') {
   $secret=(string)config('floodsense.admin_invite');
   if(strlen($secret)<16 || !hash_equals($secret,(string)$r->admin_invite)) throw ValidationException::withMessages(['admin_invite'=>'Registrasi admin membutuhkan kode undangan yang sah. Hubungi pengelola.']);
  }
  if(strlen($r->password)>72) throw ValidationException::withMessages(['password'=>'Kata sandi maksimal 72 byte.']);
  $u=new User(['name'=>trim($r->name),'email'=>$d['email'],'phone'=>$d['phone'],'region'=>$r->region,'password'=>$r->password,'consented_at'=>now()]);
  $u->role=$r->role; $u->save(); return $this->session($u,201);
 }
 public function login(Request $r) {
  $d=$r->validate(['identifier'=>'required|string|max:255','password'=>'required|string|max:72']);
  if(strlen($d['password'])>72) return response()->json(['message'=>'Email/nomor HP atau kata sandi tidak sesuai.'],401);
  $id=trim($d['identifier']);
  $u=str_contains($id,'@') ? User::where('email',strtolower($id))->first() : User::where('phone',$this->phone($id))->first();
  if(!$u || !Hash::check($d['password'],$u->password)) return response()->json(['message'=>'Email/nomor HP atau kata sandi tidak sesuai.'],401);
  return $this->session($u);
 }
 public function me(Request $r) {return response()->json(['user'=>$this->profile($r->user())]);}
 public function logout(Request $r) {$r->user()->currentAccessToken()->delete();return response()->json(['message'=>'Sesi telah diakhiri.']);}
 public function home(Request $r,string $role) {abort_unless($r->user()->role===$role,403,'Akses tidak diizinkan.');return response()->json(['role'=>$role,'user'=>$this->profile($r->user())]);}
}
