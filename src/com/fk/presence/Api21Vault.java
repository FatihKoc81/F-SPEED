package com.fk.presence;
import android.content.Context;
import android.security.KeyPairGeneratorSpec;
import android.util.AtomicFile;
import org.json.JSONObject;
import java.io.*;
import java.math.BigInteger;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.Calendar;
import javax.crypto.Cipher;
import javax.crypto.spec.GCMParameterSpec;
import javax.crypto.spec.SecretKeySpec;
import javax.security.auth.x500.X500Principal;

/** API21-compatible encrypted, non-backed-up state. Never resets corrupted or missing old identity. */
public final class Api21Vault implements RestCore.Store {
 private static final String ALIAS="fk_presence_rest_install_v1";
 private static final int MAGIC=0x464b5231,MAX=65536;
 private final Context ctx;private final AtomicFile file;private final byte[] aad;private final SecureRandom rng=new SecureRandom();
 public Api21Vault(Context context){
  ctx=context.getApplicationContext();file=new AtomicFile(new File(ctx.getNoBackupFilesDir(),"fk_presence_rest_state_v1"));
  aad=(ctx.getPackageName()+":fkPresenceRest:v1").getBytes(StandardCharsets.UTF_8);
 }
 private KeyStore ks()throws Exception{KeyStore k=KeyStore.getInstance("AndroidKeyStore");k.load(null);return k;}
 private KeyStore key(boolean create)throws Exception{
  KeyStore k=ks();if(k.containsAlias(ALIAS))return k;if(!create)throw new GeneralSecurityException();
  Calendar start=Calendar.getInstance(),end=Calendar.getInstance();end.add(Calendar.YEAR,25);
  KeyPairGeneratorSpec spec=new KeyPairGeneratorSpec.Builder(ctx).setAlias(ALIAS).setSubject(new X500Principal("CN=FK anonymous test state"))
   .setSerialNumber(BigInteger.ONE).setStartDate(start.getTime()).setEndDate(end.getTime()).setKeySize(2048).build();
  KeyPairGenerator g=KeyPairGenerator.getInstance("RSA","AndroidKeyStore");g.initialize(spec);g.generateKeyPair();return ks();
 }
 @Override public synchronized RestCore.State load()throws Exception{
  KeyStore k=ks();boolean oldKey=k.containsAlias(ALIAS);boolean oldFile=file.getBaseFile().exists()||new File(file.getBaseFile()+".bak").exists();
  if(!oldFile&&!oldKey)return new RestCore.State();
  if(!oldFile||!oldKey)throw new GeneralSecurityException("Private state unavailable");
  if(file.getBaseFile().length()>MAX)throw new GeneralSecurityException();
  byte[] raw=file.readFully();if(raw.length>MAX||raw.length<256)throw new GeneralSecurityException();
  try(DataInputStream in=new DataInputStream(new ByteArrayInputStream(raw))){
   if(in.readInt()!=MAGIC)throw new GeneralSecurityException();int len=in.readUnsignedShort();if(len<128||len>512)throw new GeneralSecurityException();
   byte[] wrapped=new byte[len];in.readFully(wrapped);byte[] iv=new byte[12];in.readFully(iv);byte[] encrypted=new byte[in.available()];in.readFully(encrypted);
   Cipher rsa=Cipher.getInstance("RSA/ECB/PKCS1Padding");rsa.init(Cipher.DECRYPT_MODE,k.getKey(ALIAS,null));byte[] aes=rsa.doFinal(wrapped);
   try{if(aes.length!=32)throw new GeneralSecurityException();Cipher gcm=Cipher.getInstance("AES/GCM/NoPadding");gcm.init(Cipher.DECRYPT_MODE,new SecretKeySpec(aes,"AES"),new GCMParameterSpec(128,iv));gcm.updateAAD(aad);
    JSONObject j=new JSONObject(new String(gcm.doFinal(encrypted),StandardCharsets.UTF_8));RestCore.State s=new RestCore.State();s.consent=j.getBoolean("consent");s.pending=j.getBoolean("pending");s.creating=j.getBoolean("creating");s.pathsRemoved=j.getBoolean("pathsRemoved");s.hadData=j.getBoolean("hadData");s.uid=j.getString("uid");s.refresh=j.getString("refresh");s.conn=j.getString("conn");s.attemptUtcMs=j.getLong("attempt");
    if((s.hadData||!s.uid.isEmpty()||!s.refresh.isEmpty())&&!s.hasIdentity())throw new GeneralSecurityException();return s;
   }finally{java.util.Arrays.fill(aes,(byte)0);}
  }
 }
 @Override public synchronized void save(RestCore.State s)throws Exception{
  JSONObject j=new JSONObject().put("consent",s.consent).put("pending",s.pending).put("creating",s.creating).put("pathsRemoved",s.pathsRemoved).put("hadData",s.hadData).put("uid",s.uid).put("refresh",s.refresh).put("conn",s.conn).put("attempt",s.attemptUtcMs);
  byte[] aes=new byte[32],iv=new byte[12];rng.nextBytes(aes);rng.nextBytes(iv);byte[] encrypted,wrapped;
  try{Cipher gcm=Cipher.getInstance("AES/GCM/NoPadding");gcm.init(Cipher.ENCRYPT_MODE,new SecretKeySpec(aes,"AES"),new GCMParameterSpec(128,iv));gcm.updateAAD(aad);encrypted=gcm.doFinal(j.toString().getBytes(StandardCharsets.UTF_8));
   KeyStore k=key(true);Cipher rsa=Cipher.getInstance("RSA/ECB/PKCS1Padding");rsa.init(Cipher.ENCRYPT_MODE,k.getCertificate(ALIAS).getPublicKey());wrapped=rsa.doFinal(aes);
  }finally{java.util.Arrays.fill(aes,(byte)0);}
  if(wrapped.length+encrypted.length+20>MAX)throw new GeneralSecurityException();FileOutputStream out=file.startWrite();
  try{DataOutputStream d=new DataOutputStream(out);d.writeInt(MAGIC);d.writeShort(wrapped.length);d.write(wrapped);d.write(iv);d.write(encrypted);d.flush();file.finishWrite(out);}catch(Exception e){file.failWrite(out);throw e;}
 }
}
