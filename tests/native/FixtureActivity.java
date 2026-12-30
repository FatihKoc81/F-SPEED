package com.example.fkrestfixture;
import android.app.Activity;
import android.os.Bundle;
import android.util.Log;
import java.io.*;
import java.nio.charset.StandardCharsets;
import com.fk.presence.Api21Vault;
import com.fk.presence.RestCore;
public final class FixtureActivity extends Activity {
 @Override protected void onCreate(Bundle b){super.onCreate(b);android.widget.TextView label=new android.widget.TextView(this);label.setText("Disposable offline vault check");setContentView(label);new Thread(()->runFixture(),"vault-fixture").start();}
 private void runFixture(){
  Log.i("FK_REST_FIXTURE","BEGIN API"+android.os.Build.VERSION.SDK_INT);
  try{
   Api21Vault v=new Api21Vault(this);RestCore.State st=v.load();if(st.consent)throw new AssertionError("default not off");
   st.consent=true;st.uid="SyntheticUID";st.refresh="synthetic-not-real-refresh-token";st.conn="abcdefghijklmnopqrstuvwxyz123456";st.hadData=true;v.save(st);
   RestCore.State read=v.load();if(!read.hasIdentity()||!read.consent||!st.refresh.equals(read.refresh))throw new AssertionError("round trip failed");
   File f=new File(getNoBackupFilesDir(),"fk_presence_rest_state_v1");byte[] raw=new byte[(int)f.length()];try(DataInputStream in=new DataInputStream(new FileInputStream(f))){in.readFully(raw);}
   if(new String(raw,StandardCharsets.ISO_8859_1).contains(st.refresh)||new String(raw,StandardCharsets.ISO_8859_1).contains(st.uid))throw new AssertionError("plaintext token or UID");
   byte[] bad=raw.clone();bad[bad.length-1]^=1;try(OutputStream o=new FileOutputStream(f)){o.write(bad);}boolean failed=false;try{v.load();}catch(Exception e){failed=true;}if(!failed)throw new AssertionError("tamper accepted");
   if(!f.delete())throw new AssertionError("test fixture delete failed");failed=false;try{v.load();}catch(Exception e){failed=true;}if(!failed)throw new AssertionError("lost file did not fail closed");
   Log.i("FK_REST_FIXTURE","PASS actual Android API"+android.os.Build.VERSION.SDK_INT+" Keystore encrypted nonbackup state, roundtrip, no plaintext, tamper and lost state rejection");
  }catch(Throwable t){Log.e("FK_REST_FIXTURE","FAIL native vault",t);}runOnUiThread(this::finish);
 }
}
