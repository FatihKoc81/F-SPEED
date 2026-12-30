package com.fk.presence;
import android.app.Activity;
import android.app.AlertDialog;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Base64;
import org.json.JSONObject;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.concurrent.*;

/** Isolated future adapter. Must pass real API21/22 emulator & backend fixture gates before integration. */
public final class RestPresenceAndroid {
 private static volatile boolean configured,foreground,userAllows;
 private static volatile RestCore.State snapshot=new RestCore.State();
 private static volatile RestCore.Result result=RestCore.Result.OFF;
 private static final ScheduledExecutorService worker=Executors.newSingleThreadScheduledExecutor();
 private static final Handler main=new Handler(Looper.getMainLooper());
 private static final SecureRandom random=new SecureRandom();
 private static RestCore core;private static RestHttps net;private static File deny;private static ScheduledFuture<?> loop;
 private RestPresenceAndroid(){}
 public static synchronized void install(Activity a,String slug){
  if(configured)return;
  try{
   Context ctx=a.getApplicationContext();JSONObject j;
   try(InputStream in=ctx.getAssets().open("fk-presence-test.json");ByteArrayOutputStream b=new ByteArrayOutputStream()){
    byte[] buf=new byte[1024];int n;while((n=in.read(buf))!=-1){if(b.size()+n>16384)return;b.write(buf,0,n);}j=new JSONObject(b.toString("UTF-8"));
   }
   if(!j.optBoolean("enabled",false)||!ctx.getPackageName().equals(j.optString("packageName"))||!slug.equals(j.optString("slug")))return;
   net=new RestHttps(ctx.getPackageName(),j.getString("namespace"),j.getString("projectId"),j.getString("databaseUrl"),j.getString("applicationId"),j.getString("apiKey"),slug);
   deny=new File(ctx.getNoBackupFilesDir(),"fk_presence_rest_deny_v1");
   core=new RestCore(new Api21Vault(ctx),net,new RestCore.Gate(){
    public boolean foreground(){return foreground;}
    public boolean localConsentAllowsWrite(){return userAllows&&!deny.exists();}
    public long utcMs(){return System.currentTimeMillis();}
    public long elapsedMs(){return SystemClock.elapsedRealtime();}
    public String randomConnection(){byte[] b=new byte[24];random.nextBytes(b);return Base64.encodeToString(b,Base64.URL_SAFE|Base64.NO_WRAP|Base64.NO_PADDING);}
   });
   snapshot=core.state();if(!core.storageHealthy())result=RestCore.Result.IDENTITY_RECOVERY_REQUIRED;userAllows=snapshot.consent&&!snapshot.pending&&!deny.exists();configured=true;
   // Durable deny marker overrides previous encrypted consent even after a crash before deletion queued.
   if(deny.exists()&&snapshot.consent)worker.execute(()->{core.setConsent(false);snapshot=core.state();});
   if(foreground)start();
  }catch(Exception ignored){configured=false;userAllows=false;core=null;net=null;}
 }
 public static boolean available(){return configured;}
 public static synchronized void foreground(boolean on){
  foreground=on;
  if(!configured)return;
  if(on)start();else{
   if(loop!=null)loop.cancel(false);loop=null;
   net.cancel();worker.execute(()->{core.removeForegroundPresence();snapshot=core.state();});
  }
 }
 private static synchronized void start(){
  if(!configured||!foreground||loop!=null&&!loop.isDone())return;
  if(!snapshot.consent&&!snapshot.pending)return;
  loop=worker.scheduleWithFixedDelay(()->{
   if(!foreground)return;
   try{
    if(deny.exists()&&core.state().consent)core.setConsent(false);
    result=core.step();snapshot=core.state();
   }catch(Exception ignored){result=RestCore.Result.NO_CONNECTION;}
  },0,60000,TimeUnit.MILLISECONDS);
 }
 private static boolean durableDeny(){
  userAllows=false;
  try(FileOutputStream o=new FileOutputStream(deny)){o.write(1);o.getFD().sync();return true;}catch(Exception ignored){return false;}
 }
 private static void allow(Activity a){
  worker.execute(()->{
   if(!foreground||!core.setConsent(true)){snapshot=core.state();return;}
   // Remove deny only after successful durable explicit consent; if delete fails, gate remains closed.
   if(deny.exists()&&!deny.delete()){core.setConsent(false);snapshot=core.state();return;}
   userAllows=true;snapshot=core.state();start();
  });
 }
 private static void revoke(Activity a){
  // Immediately cancel writes, durable local deny survives kill before asynchronous delete.
  boolean durable=durableDeny();net.cancel();
  worker.execute(()->{core.setConsent(false);snapshot=core.state();if(foreground)result=core.step();snapshot=core.state();start();});
  if(!durable)new AlertDialog.Builder(a).setTitle("Ölçüm durduruldu").setMessage("Kalıcı silme isteği kaydedilemedi. Uygulamayı kapatıp ayarlardan silme durumunu kontrol edin.").setPositiveButton("Tamam",null).show();
 }
 public static void showConsent(Activity a){
  if(!configured||!foreground||a.isFinishing()||a.isDestroyed())return;
  RestCore.State s=snapshot;
  if(s.pending||s.creating||result==RestCore.Result.IDENTITY_RECOVERY_REQUIRED){new AlertDialog.Builder(a).setTitle("Test ölçümü kapalı / işlem bekliyor").setMessage("Yeni ölçüm yapılmaz. Önceki anonim kimlik veya silme işlemi doğrulanmadan yeni kimlik oluşturulmaz.").setPositiveButton("Yeniden dene",(d,w)->{worker.execute(()->{if(foreground)result=core.step();snapshot=core.state();});}).setNegativeButton("Kapat",null).show();return;}
  String disclosure="İsteğe bağlı TEST ölçümü, varsayılan kapalı. Yalnız ön plandayken anonim kurulum kimliği ve sunucu zaman damgası en fazla 60 saniyede bir ayrı test sunucusuna gönderilir. Son 2 dakikadaki izinli kurulum yaklaşık etkinliği gösterir; gerçek kişi, Google Play testçi veya kesin çevrimiçi sayısı değildir. Bağlantı aniden kesildiğinde kayıt en çok 2 dakika görünür; kapatınca kendi kayıtlarının silinmesi denenir. E-posta, oyun, konum, reklam kimliği gönderilmez. Ham son görülme saklama süresi en çok 7 gün doğrulanmalıdır.";
  if(s.consent&&userAllows&&!deny.exists())new AlertDialog.Builder(a).setTitle("Test ölçümü açık").setMessage(disclosure).setPositiveButton("Kapat ve verilerimi sil",(d,w)->revoke(a)).setNegativeButton("Vazgeç",null).show();
  else new AlertDialog.Builder(a).setTitle("Test ölçümüne izin ver?").setMessage(disclosure).setPositiveButton("İzin ver",(d,w)->allow(a)).setNegativeButton("İzin verme",null).show();
 }
}
