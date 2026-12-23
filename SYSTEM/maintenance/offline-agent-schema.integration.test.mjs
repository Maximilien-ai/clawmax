import { describe,it,expect,afterEach } from 'vitest'
import fs from 'node:fs'
import path from 'node:path'
import { pathToFileURL } from 'node:url'
import { createHash } from 'node:crypto'
import { DatabaseSync } from 'node:sqlite'
import { migrateConventionalAgentSchemas } from './offline-agent-schema.mjs'
import { loadPinnedSchemaBackend } from './offline-agent-schema-sdk.mjs'
const sdk=process.env.CLAWMAX_TEST_OPENCLAW_ROOT
if(!sdk)throw Error('Explicit synthetic SDK source required')
const load=file=>import(pathToFileURL(path.join(sdk,file)).href)
const [{seedOpenClawAgentSchemaV21},{seedOpenClawAgentSchemaV22},{resolveZstdCodec},{closeOpenClawStateDatabaseForTest},{closeOpenClawAgentDatabasesForTest}]=await Promise.all([
load('src/state/openclaw-agent-schema-v21.test-support.ts'),load('src/state/openclaw-agent-schema-v22.test-support.ts'),load('src/infra/zstd-codec.ts'),load('src/state/openclaw-state-db.ts'),load('src/state/openclaw-agent-db.ts'),
])
const originalEnv={...process.env},roots=[]
afterEach(async()=>{
 closeOpenClawAgentDatabasesForTest();closeOpenClawStateDatabaseForTest()
 for(const key of Object.keys(process.env))if(!(key in originalEnv))delete process.env[key]
 Object.assign(process.env,originalEnv)
 for(const root of roots.splice(0))fs.rmSync(root,{recursive:true,force:true})
})
const digest=f=>createHash('sha256').update(fs.readFileSync(f)).digest('hex')
function fixture(versions=[21,22]) {
 const root=fs.realpathSync(fs.mkdtempSync('/private/tmp/clawmax-offline-adapter-'));roots.push(root)
 const stateRoot=path.join(root,'state'),operationRoot=path.join(root,'operation')
 fs.mkdirSync(path.join(stateRoot,'state'),{recursive:true});fs.mkdirSync(operationRoot,{mode:0o700})
 const shared=path.join(stateRoot,'state/openclaw.sqlite'),db=new DatabaseSync(shared)
 try{
  db.exec(fs.readFileSync(new URL('./fixtures/openclaw-state-v17.sql',import.meta.url),'utf8'))
  db.exec("PRAGMA user_version=17; INSERT INTO schema_meta VALUES('primary','global',17,NULL,'2026.9.5',1,1)")
  db.prepare('INSERT INTO config_machine_state VALUES(?,?,?)').run('synthetic-kept','{"owner":true}',1)
 }finally{db.close()}
 const inventory=versions.map((version,i)=>`fixture-${i}`)
 for(const [i,version] of versions.entries()) {
  const dir=path.join(stateRoot,'agents',inventory[i],'agent');fs.mkdirSync(dir,{recursive:true})
  const d=new DatabaseSync(path.join(dir,'openclaw-agent.sqlite'))
  try{
   ;(version===21?seedOpenClawAgentSchemaV21:seedOpenClawAgentSchemaV22)(d,inventory[i])
   d.exec(`INSERT INTO session_nodes(session_key,current_session_id,entry_json,updated_at) VALUES('agent:fixture:history','hot','{"sessionId":"hot","updatedAt":2}',2);
   INSERT INTO session_windows(session_id,session_key,created_at,updated_at) VALUES('hot','agent:fixture:history',1,2);
   INSERT INTO transcript_events(rowid,session_id,seq,event_json,created_at) VALUES(41,'hot',7,'{"synthetic":"snow雪"}',11);`)
  }finally{d.close()}
 }
 const sentinels=['openclaw.json','encryption.key','workspace/owner.txt','extensions/synthetic/package.json']
 for(const relative of sentinels){const f=path.join(stateRoot,relative);fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,'synthetic-owner-preserved\n',{mode:0o600})}
 Object.assign(process.env,{OPENCLAW_STATE_DIR:stateRoot,HOME:root,USERPROFILE:root,OPENCLAW_HOME:root,OPENCLAW_CONFIG_PATH:path.join(stateRoot,'openclaw.json'),OPENCLAW_NO_RESPAWN:'1',OPENCLAW_DEFER_SHELL_ENV_FALLBACK:'1'})
 return {root,stateRoot,operationRoot,shared,inventory,sentinels,options:{stateRoot,operationRoot,inventory,writersStopped:true,conventionalInventoryComplete:true},file:(i=0)=>path.join(stateRoot,'agents',inventory[i],'agent/openclaw-agent.sqlite')}
}
function sql(file,run){const d=new DatabaseSync(file);try{return run(d)}finally{d.close()}}
function observed(f){return sql(f,d=>({version:d.prepare('PRAGMA user_version').get().user_version,meta:d.prepare("SELECT role,schema_version,agent_id FROM schema_meta WHERE meta_key='primary'").get(),schema:d.prepare('SELECT name,sql FROM sqlite_schema ORDER BY name').all()}))}
function assertSentinels(f){for(const relative of f.sentinels)expect(fs.readFileSync(path.join(f.stateRoot,relative),'utf8')).toBe('synthetic-owner-preserved\n')}
async function backend(){return loadPinnedSchemaBackend(sdk)}
describe('real c074 maintenance on explicit conventional synthetic inventory',()=>{
 it('migrates genuine21/22 with genuine shared17 and preserves history/settings',async()=>{
  const f=fixture(),sharedBefore=observed(f.shared)
  const result=await migrateConventionalAgentSchemas(f.options,await backend())
  expect(result).toMatchObject({status:'COMPLETE',completed:2,attempted:2,sharedVersion:17})
  expect(observed(f.shared)).toEqual(sharedBefore)
  expect(sql(f.shared,d=>d.prepare('SELECT value_json FROM config_machine_state').all())).toEqual([{value_json:'{"owner":true}'}])
  for(let i=0;i<2;i++) {
   expect(observed(f.file(i)).version).toBe(24)
   const row=sql(f.file(i),d=>d.prepare('SELECT * FROM transcript_events WHERE rowid=41').get())
   const text=row.event_zstd?resolveZstdCodec().decompress(row.event_zstd,Number(row.event_utf8_bytes)).toString('utf8'):row.event_json
   expect(text).toBe('{"synthetic":"snow雪"}')
  }
  assertSentinels(f)
  expect(await migrateConventionalAgentSchemas(f.options,await backend())).toMatchObject({status:'COMPLETE',completed:2,attempted:0})
 })
 for(const shape of ['missing','mismatched','wrong-owner'])it(`refuses ${shape} metadata before mutation of any store`,async()=>{
  const f=fixture()
  sql(f.file(1),d=>d.exec(shape==='missing'?"DELETE FROM schema_meta":shape==='mismatched'?"UPDATE schema_meta SET schema_version=20":"UPDATE schema_meta SET agent_id='other'"))
  const before=[f.shared,f.file(),f.file(1)].map(digest)
  expect(await migrateConventionalAgentSchemas(f.options,await backend())).toMatchObject({status:'REFUSED',attempted:0,code:'METADATA_REFUSED'})
  expect([f.shared,f.file(),f.file(1)].map(digest)).toEqual(before);assertSentinels(f)
 })
 it('retains durable intent after publication, reconciles once, then resumes next store',async()=>{
  const f=fixture(),real=await backend();let calls=0
  const interrupted={...real,migrate:async(...args)=>{calls++;return real.migrate(...args)},afterPublication:async()=>{throw Error('synthetic interruption')}}
  expect(await migrateConventionalAgentSchemas(f.options,interrupted)).toMatchObject({status:'PARTIAL',attempted:1,completed:0})
  expect(observed(f.file()).version).toBe(24);expect(observed(f.file(1)).version).toBe(22)
  const resumed={...real,migrate:async(...args)=>{calls++;return real.migrate(...args)}}
  expect(await migrateConventionalAgentSchemas(f.options,resumed)).toMatchObject({status:'COMPLETE',attempted:1,completed:2})
  expect(calls).toBe(2);expect(observed(f.shared).version).toBe(17);assertSentinels(f)
 })
 it('stops after unsupported historical shape and never attempts later stores',async()=>{
  const f=fixture([22,21]);sql(f.file(),d=>d.exec('ALTER TABLE session_transcript_fts_rows ADD COLUMN unowned TEXT'))
  const before=digest(f.file(1)),r=await migrateConventionalAgentSchemas(f.options,await backend())
  expect(r.status).not.toBe('COMPLETE');expect(r.attempted).toBe(0);expect(r.code).toBe('HISTORICAL_SCHEMA_REFUSED')
  expect(digest(f.file(1))).toBe(before);assertSentinels(f)
 })
 for(const shape of ['symlink','hardlink','wal-link','incomplete-inventory'])it(`refuses ${shape} before SDK mutation`,async()=>{
  const f=fixture();const before=[f.shared,f.file(),f.file(1)].map(digest)
  if(shape==='symlink'){fs.renameSync(f.file(),f.file()+'.original');fs.symlinkSync(f.file()+'.original',f.file())}
  if(shape==='hardlink')fs.linkSync(f.file(),path.join(f.root,'alias.sqlite'))
  if(shape==='wal-link')fs.symlinkSync(f.file(1),f.file()+'-wal')
  const options=shape==='incomplete-inventory'?{...f.options,inventory:[f.inventory[0]]}:f.options
  expect(await migrateConventionalAgentSchemas(options,await backend())).toMatchObject({status:'REFUSED',attempted:0})
  expect([f.shared,f.file(),f.file(1)].map(digest)).toEqual(before);assertSentinels(f)
 })
 it('emits fixed bounded fields without fixture IDs, paths or backend errors',async()=>{
  const f=fixture([21]);const r=await migrateConventionalAgentSchemas(f.options,{...(await backend()),withMaintenance:async()=>{throw Error(f.root)}})
  expect(JSON.stringify(r)).not.toContain(f.root);expect(JSON.stringify(r)).not.toContain(f.inventory[0])
  expect(Object.keys(r).sort()).toEqual(['attempted','code','completed','remaining','status','total'])
 })
 it('includes committed WAL data and preserves its rows during conversion',async()=>{
  const f=fixture([21]),d=new DatabaseSync(f.file())
  try{
   d.exec("PRAGMA journal_mode=WAL; INSERT INTO transcript_events(rowid,session_id,seq,event_json,created_at) VALUES(42,'hot',8,'{\"wal\":true}',12)")
   expect(fs.existsSync(f.file()+'-wal')).toBe(true)
   expect(await migrateConventionalAgentSchemas(f.options,await backend())).toMatchObject({status:'COMPLETE',completed:1})
   expect(sql(f.file(),q=>q.prepare('SELECT count(*) AS n FROM transcript_events').get().n)).toBe(2)
  }finally{d.close()}
 })
 it('refuses a genuine live gateway owner without mutating stores',async()=>{
  const f=fixture([21]);const {acquireGatewayLock}=await load('src/infra/gateway-lock.ts')
  const lock=await acquireGatewayLock({env:process.env,allowInTests:true,role:'gateway'})
  expect(lock).toBeTruthy();const before=[f.shared,f.file()].map(digest)
  try{expect(await migrateConventionalAgentSchemas(f.options,await backend())).toMatchObject({status:'REFUSED',attempted:0});expect([f.shared,f.file()].map(digest)).toEqual(before)}finally{await lock.release()}
 })
 it('does not steal a genuine concurrently held maintenance lease',async()=>{
  const f=fixture([21]);const {withAgentDatabaseMaintenanceLease}=await load('src/state/openclaw-agent-db-maintenance-lease.ts')
  let ready,release;const entered=new Promise(r=>{ready=r}),done=new Promise(r=>{release=r})
  const holding=withAgentDatabaseMaintenanceLease({env:process.env,schemaPolicy:'existing',processBound:true},async owner=>{ready();await done;owner.assertOwned()})
  await entered;const before=digest(f.file())
  try{expect(await migrateConventionalAgentSchemas(f.options,await backend())).toMatchObject({status:'REFUSED',attempted:0});expect(digest(f.file())).toBe(before)}finally{release();await holding}
 })

})
