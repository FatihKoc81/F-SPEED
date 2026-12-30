package com.fk.presence;

/** Pure serial state engine for a future API21/22 approximate TEST source. No network queue. */
public final class RestCore {
 public static final long RATE_MS=60000L;
 public static final class State {
  public boolean consent,pending,creating,pathsRemoved,hadData;
  public String uid="",refresh="",conn="";
  public long attemptUtcMs;
  public State copy(){State s=new State();s.consent=consent;s.pending=pending;s.creating=creating;s.pathsRemoved=pathsRemoved;s.hadData=hadData;s.uid=uid;s.refresh=refresh;s.conn=conn;s.attemptUtcMs=attemptUtcMs;return s;}
  public boolean hasIdentity(){return validUid(uid)&&!refresh.isEmpty()&&validConn(conn);}
 }
 public static final class Token {
  public final String uid,id,refresh;public final long expiresElapsed;
  public Token(String u,String i,String r,long e){uid=u;id=i;refresh=r;expiresElapsed=e;}
 }
 public interface Store { State load() throws Exception; void save(State s) throws Exception; }
 public interface Transport {
  Token create() throws Exception; Token refresh(String existingRefresh) throws Exception;
  boolean putLastSeen(Token t) throws Exception; boolean putPresence(Token t,String conn) throws Exception;
  boolean deletePresence(Token t,String conn) throws Exception; boolean deleteLastSeen(Token t) throws Exception;
  boolean deleteAccount(Token t) throws Exception;
 }
 public interface Gate { boolean foreground(); boolean localConsentAllowsWrite(); long utcMs(); long elapsedMs(); String randomConnection(); }
 public enum Result { OFF, RATE_LIMITED, APPROXIMATE_RECORDED, NO_CONNECTION, IDENTITY_RECOVERY_REQUIRED, DELETE_PENDING, DELETED }
 private final Store store;private final Transport net;private final Gate gate;private State st;private Token token;private boolean invalidStorage;
 public RestCore(Store a,Transport b,Gate c){store=a;net=b;gate=c;try{st=a.load();if(st==null)throw new IllegalStateException();}catch(Exception e){invalidStorage=true;st=new State();}}
 public synchronized State state(){return st.copy();}
 public synchronized boolean storageHealthy(){return !invalidStorage;}
 private void persist(State next)throws Exception{store.save(next.copy());st=next;}
 public synchronized boolean setConsent(boolean yes){
  if(invalidStorage||(yes&&!gate.foreground()))return false;
  try{State n=st.copy();if(yes){if(n.pending||n.creating)return false;n.consent=true;}else{n.consent=false;n.pending=n.hasIdentity()||n.hadData||n.creating;n.pathsRemoved=false;}persist(n);return true;}catch(Exception e){invalidStorage=true;token=null;return false;}
 }
 private static boolean validUid(String u){return u!=null&&u.matches("[A-Za-z0-9_-]{1,128}");}
 private static boolean validConn(String u){return u!=null&&u.matches("[A-Za-z0-9_-]{22,64}");}
 private boolean usable(Token t){return t!=null&&validUid(t.uid)&&t.uid.equals(st.uid)&&t.id!=null&&!t.id.isEmpty()&&t.expiresElapsed-gate.elapsedMs()>15000L;}
 private boolean mayWrite(){return !invalidStorage&&gate.foreground()&&gate.localConsentAllowsWrite()&&st.consent&&!st.pending;}
 private Token identity(boolean allowNew)throws Exception{
  if(usable(token))return token;
  if(st.hasIdentity()){
   Token t=net.refresh(st.refresh);if(t==null||!st.uid.equals(t.uid)||t.refresh==null||t.refresh.isEmpty())throw new SecurityException();
   State n=st.copy();n.refresh=t.refresh;persist(n);token=t;return token;
  }
  if(!allowNew||!mayWrite()||st.creating||st.hadData)return null;
  String conn=gate.randomConnection();if(!validConn(conn))throw new SecurityException();
  State pending=st.copy();pending.creating=true;pending.conn=conn;persist(pending);
  // Ambiguous create (timeout or crash) stays durable creating=true. No repeat account farming.
  Token t=net.create();if(t==null||!validUid(t.uid)||t.refresh==null||t.refresh.isEmpty()||t.id==null||t.id.isEmpty())throw new SecurityException();
  State n=st.copy();n.creating=false;n.uid=t.uid;n.refresh=t.refresh;persist(n);token=t;return t;
 }
 public synchronized Result step(){
  if(invalidStorage)return Result.IDENTITY_RECOVERY_REQUIRED;
  if(!gate.foreground())return Result.OFF;
  if(st.pending)return deleteOwned();
  if(!mayWrite())return Result.OFF;
  if(st.creating&&!st.hasIdentity())return Result.IDENTITY_RECOVERY_REQUIRED;
  long now=gate.utcMs();if(st.attemptUtcMs>0 && now-st.attemptUtcMs<RATE_MS)return Result.RATE_LIMITED;
  try{
   State n=st.copy();n.attemptUtcMs=now;persist(n);
   Token t=identity(true);if(t==null)return Result.IDENTITY_RECOVERY_REQUIRED;
   if(!mayWrite())return Result.OFF;
   n=st.copy();n.hadData=true;persist(n); // conservative: request can commit before acknowledgement
   if(!net.putLastSeen(t))return Result.NO_CONNECTION;
   if(!mayWrite())return Result.OFF;
   if(!net.putPresence(t,st.conn))return Result.NO_CONNECTION;
   if(!mayWrite()){removeForegroundPresence();return Result.OFF;}
   return Result.APPROXIMATE_RECORDED;
  }catch(Exception e){return st.creating&&!st.hasIdentity()?Result.IDENTITY_RECOVERY_REQUIRED:Result.NO_CONNECTION;}
 }
 /** Best effort only; REST has NO onDisconnect. Backend must TTL age all presence. */
 public synchronized boolean removeForegroundPresence(){
  if(invalidStorage||!st.hasIdentity()||!usable(token))return false;
  try{return net.deletePresence(token,st.conn);}catch(Exception e){return false;}
 }
 private Result deleteOwned(){
  if(!st.hasIdentity())return Result.DELETE_PENDING; // lost identity: never claim deleted or create fresh
  try{
   Token t=identity(false);if(t==null)return Result.DELETE_PENDING;
   if(!st.pathsRemoved){
    if(!net.deletePresence(t,st.conn)||!net.deleteLastSeen(t))return Result.DELETE_PENDING;
    State n=st.copy();n.pathsRemoved=true;persist(n);
   }
   if(!net.deleteAccount(t))return Result.DELETE_PENDING;
   persist(new State());token=null;return Result.DELETED;
  }catch(Exception e){return Result.DELETE_PENDING;}
 }
}
