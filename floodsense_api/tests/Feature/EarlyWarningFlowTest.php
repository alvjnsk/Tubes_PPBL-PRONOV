<?php
namespace Tests\Feature;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Hash;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class EarlyWarningFlowTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        // Intentionally isolated from floodsense_S5. Requires pdo_sqlite.
        config(['database.default' => 'sqlite', 'database.connections.sqlite.database' => ':memory:',
            'database.connections.sqlite.url' => null, 'cache.default' => 'array', 'session.driver' => 'array']);
        DB::purge('sqlite');
        $this->artisan('migrate')->assertExitCode(0);
    }

    private function account(string $role, string $suffix): User
    {
        $id = DB::table('users')->insertGetId(['name'=>'Test '.$suffix,
            'email'=>$suffix.'@example.test', 'password'=>Hash::make('Test12345!'),
            'role'=>$role, 'region'=>'Braga', 'created_at'=>now(), 'updated_at'=>now()]);
        return User::findOrFail($id);
    }

    public function test_roles_and_report_ownership(): void
    {
        $citizen = $this->account('warga','first');
        $other = $this->account('warga','second');
        $admin = $this->account('admin','admin');
        $volunteer = $this->account('relawan','volunteer');
        Sanctum::actingAs($citizen);
        $id = $this->postJson('/api/early-warning/reports', [
            'region'=>'Braga','location'=>'Lokasi uji','description'=>'Data pengujian','water_cm'=>65,'road_access'=>'Terputus',
            'observed_at'=>now()->subMinute()->toIso8601String(),
        ])->assertCreated()->json('id');
        $this->postJson('/api/early-warning/reports/'.$id.'/review', ['status'=>'Terverifikasi','review_note'=>'Uji'])->assertForbidden();
        Sanctum::actingAs($other);
        $this->getJson('/api/early-warning/reports/'.$id)->assertForbidden();
        $this->getJson('/api/early-warning/reports')->assertJsonCount(0,'reports');
        Sanctum::actingAs($volunteer);
        $this->getJson('/api/early-warning/points')->assertForbidden();
        $this->getJson('/api/early-warning/alerts')->assertForbidden();
        $this->postJson('/api/early-warning/alerts/1/read')->assertForbidden();
        $this->postJson('/api/early-warning/readings', [])->assertForbidden();
        $this->getJson('/api/early-warning/reports')->assertForbidden();
        Sanctum::actingAs($admin);
        $this->getJson('/api/early-warning/reports/'.$id)->assertOk()->assertJsonPath('report.road_access','Terputus')->assertJsonPath('report.reporter_name','Test first');
        $this->getJson('/api/verifikasi')->assertNotFound();
        $this->postJson('/api/early-warning/reports/'.$id.'/review', ['status'=>'Terverifikasi','review_note'=>'Uji'])->assertOk();
        Sanctum::actingAs($citizen);
        $this->getJson('/api/early-warning/reports/'.$id)->assertJsonPath('report.status','Terverifikasi');
    }

    public function test_risk_changes_create_alert_and_model_failure_is_not_safe(): void
    {
        Sanctum::actingAs($this->account('admin','admin'));
        $id=$this->postJson('/api/early-warning/points',['region'=>'Braga','name'=>'DEMO','lat'=>-6.9175,'lng'=>107.6191])->assertCreated()->json('id');
        $data=['point_id'=>$id,'water_cm'=>80,'rain_mm'=>30,'source'=>'Uji','simulation'=>true,'observed_at'=>now()->subSeconds(5)->toIso8601String()];
        Http::fake(['*/predict'=>Http::sequence()->push(['risk'=>'Siaga','model'=>'test','demo'=>true])->push(['risk'=>'Siaga','model'=>'test','demo'=>true])->push(['risk'=>'Bahaya','model'=>'test','demo'=>true])->pushStatus(503)]);
        $this->postJson('/api/early-warning/readings',$data)->assertCreated()->assertJsonPath('published',true);
        $this->postJson('/api/early-warning/readings',$data)->assertCreated()->assertJsonPath('published',false);
        $this->postJson('/api/early-warning/readings',$data)->assertCreated()->assertJsonPath('published',true);
        $this->assertDatabaseCount('ew_alerts',2);
        $this->getJson('/api/early-warning/alerts')->assertJsonPath('alerts.0.active',true)->assertJsonPath('alerts.1.active',false);
        $this->postJson('/api/early-warning/readings',$data)->assertCreated()->assertJsonPath('risk',null);
        $this->getJson('/api/early-warning/points')->assertJsonPath('points.0.risk',null);
        $this->getJson('/api/early-warning/alerts')->assertJsonPath('alerts.0.active',false);
    }
}
