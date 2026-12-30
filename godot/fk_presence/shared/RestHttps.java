package com.fk.presence;
import android.os.SystemClock;
import android.util.Base64;
import org.json.JSONObject;
import java.net.URL;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.io.*;
import javax.net.ssl.HttpsURLConnection;

/** Firebase documented Auth/RTDB REST for TEST ONLY. All data goes to fixed TLS hosts. */
public final class RestHttps implements RestCore.Transport {
 private static final String PROJECT="fk-play-panel-metrics";
 private static final String DB="https://fk-play-panel-metrics-default-rtdb.europe-west1.firebasedatabase.app";
 private static final String AUTH="https://identitytoolkit.googleapis.com/v1/accounts:";
 private static final String REFRESH="https://securetoken.googleapis.com/v1/token";
 private final String key,slug,projectNumber;private volatile HttpsURLConnection inFlight;
 public RestHttps(String packageName,String namespace,String projectId,String url,String appId,String apiKey,String s){
  if(!"test".equals(namespace)||!PROJECT.equals(projectId)||!DB.equals(url)||!appId.matches("1:[0-9]+:android:[a-f0-9]+")||!apiKey.matches("AIza[A-Za-z0-9_-]{35}"))throw new SecurityException();
  if(!(("fspeed".equals(s)&&"com.fatihkoc.fspeed.sekiz.gamepadtest".equals(packageName))||("empires".equals(s)&&"com.fatihkoc.akinci.test".equals(packageName))))throw new SecurityException();
  key=apiKey;slug=s;projectNumber=appId.split(":")[1];
 }
 private static String enc(String v)throws Exception{return URLEncoder.encode(v,"UTF-8");}
 private String request(String endpoint,String method,String contentType,String body)throws Exception{
  URL u=new URL(endpoint);if(!"https".equals(u.getProtocol())||u.getUserInfo()!=null||u.getRef()!=null)throw new SecurityException();
  String host=u.getHost();if(!host.equals("identitytoolkit.googleapis.com")&&!host.equals("securetoken.googleapis.com")&&!host.equals("fk-play-panel-metrics-default-rtdb.europe-west1.firebasedatabase.app"))throw new SecurityException();
  HttpsURLConnection c=(HttpsURLConnection)u.openConnection();inFlight=c;
  try{
   c.setConnectTimeout(8000);c.setReadTimeout(8000);c.setUseCaches(false);c.setInstanceFollowRedirects(false);c.setRequestMethod(method);
   if(body!=null){byte[] bytes=body.getBytes(StandardCharsets.UTF_8);c.setDoOutput(true);c.setRequestProperty("Content-Type",contentType);c.setFixedLengthStreamingMode(bytes.length);try(OutputStream o=c.getOutputStream()){o.write(bytes);}}
   int status=c.getResponseCode();if(status<200||status>=300)throw new IOException("Request denied or unavailable");
   if(status==204)return "null";
   try(InputStream i=c.getInputStream(); ByteArrayOutputStream b=new ByteArrayOutputStream()){
    byte[] buf=new byte[1024];int n;while((n=i.read(buf))!=-1){if(b.size()+n>65536)throw new IOException("Response rejected");b.write(buf,0,n);}return b.toString("UTF-8");
   }
  }finally{inFlight=null;c.disconnect();}
 }
 /** Called on actual Activity pause to interrupt request; a committed write may still exist until TTL. */
 public void cancel(){HttpsURLConnection c=inFlight;if(c!=null)c.disconnect();}
 private RestCore.Token token(JSONObject j,boolean refreshed)throws Exception{
  if(refreshed&&!projectNumber.equals(j.getString("project_id")))throw new SecurityException();
  String uid=j.getString(refreshed?"user_id":"localId"),id=j.getString(refreshed?"id_token":"idToken"),r=j.getString(refreshed?"refresh_token":"refreshToken");
  if(!uid.matches("[A-Za-z0-9_-]{1,128}")||r.length()<20||r.length()>16384||id.length()>32768)throw new SecurityException();
  String[] parts=id.split("\\.");if(parts.length!=3)throw new SecurityException();
  JSONObject claims=new JSONObject(new String(Base64.decode(parts[1],Base64.URL_SAFE|Base64.NO_WRAP|Base64.NO_PADDING),StandardCharsets.UTF_8));
  // Transport from official HTTPS Auth service plus server-side token verification. Claims checked only for scope/identity, not used for trust.
  if(!PROJECT.equals(claims.optString("aud"))||!("https://securetoken.google.com/"+PROJECT).equals(claims.optString("iss"))||!uid.equals(claims.optString("sub"))||!"anonymous".equals(claims.getJSONObject("firebase").optString("sign_in_provider")))throw new SecurityException();
  long exp=Long.parseLong(j.getString(refreshed?"expires_in":"expiresIn"));if(exp<20||exp>7200)throw new SecurityException();
  return new RestCore.Token(uid,id,r,SystemClock.elapsedRealtime()+exp*1000L);
 }
 public RestCore.Token create()throws Exception{return token(new JSONObject(request(AUTH+"signUp?key="+enc(key),"POST","application/json","{\"returnSecureToken\":true}")),false);}
 public RestCore.Token refresh(String r)throws Exception{return token(new JSONObject(request(REFRESH+"?key="+enc(key),"POST","application/x-www-form-urlencoded","grant_type=refresh_token&refresh_token="+enc(r))),true);}
 private String path(RestCore.Token t,String kind,String conn)throws Exception{
  if(!t.uid.matches("[A-Za-z0-9_-]{1,128}")||(!kind.equals("lastSeen")&&!kind.equals("presence")))throw new SecurityException();
  if(kind.equals("presence")&&(conn==null||!conn.matches("[A-Za-z0-9_-]{22,64}")))throw new SecurityException();
  if(kind.equals("lastSeen")&&conn!=null)throw new SecurityException();
  return DB+"/v1/test/"+kind+"/"+slug+"/"+t.uid+(conn==null?"":"/"+conn)+".json?auth="+enc(t.id);
 }
 private boolean put(RestCore.Token t,String k,String conn)throws Exception{return Long.parseLong(request(path(t,k,conn),"PUT","application/json","{\".sv\":\"timestamp\"}").trim())>0;}
 public boolean putLastSeen(RestCore.Token t)throws Exception{return put(t,"lastSeen",null);}
 public boolean putPresence(RestCore.Token t,String c)throws Exception{return put(t,"presence",c);}
 private boolean remove(RestCore.Token t,String k,String c)throws Exception{return "null".equals(request(path(t,k,c),"DELETE",null,null).trim());}
 public boolean deletePresence(RestCore.Token t,String c)throws Exception{return remove(t,"presence",c);}
 public boolean deleteLastSeen(RestCore.Token t)throws Exception{return remove(t,"lastSeen",null);}
 public boolean deleteAccount(RestCore.Token t)throws Exception{request(AUTH+"delete?key="+enc(key),"POST","application/json",new JSONObject().put("idToken",t.id).toString());return true;}
}
