// Standalone no-profile fixture: run through the SAME loader/bridge/engine.
import fs from 'node:fs'
import path from 'node:path'
import { DatabaseSync } from 'node:sqlite'
import { createHash } from 'node:crypto'
import { loadPinnedSchemaBackend } from './offline-agent-schema-sdk.mjs'
import { migrateConventionalAgentSchemas } from './offline-agent-schema.mjs'
const sdk=process.env.CLAWMAX_PINNED_SDK_ROOT
const root=fs.realpathSync(fs.mkdtempSync(path.join(process.env.TMPDIR||'/tmp','offline-schema-smoke-')))
const stateRoot=path.join(root,'state'),operationRoot=path.join(root,'operation')
const hash=f=>createHash('sha256').update(fs.readFileSync(f)).digest('hex')
const query=(file,fn)=>{const d=new DatabaseSync(file);try{return fn(d)}finally{d.close()}}
let output
try{
 fs.mkdirSync(path.join(stateRoot,'state'),{recursive:true});fs.mkdirSync(operationRoot,{mode:0o700})
 const shared=path.join(stateRoot,'state/openclaw.sqlite')
 query(shared,d=>d.exec(fs.readFileSync(new URL('./fixtures/openclaw-state-v17.sql',import.meta.url),'utf8')+"; PRAGMA user_version=17; INSERT INTO schema_meta VALUES('primary','global',17,NULL,'synthetic',1,1)"))
 const inventory=['smoke-21','smoke-22'],files=[]
 for(const version of [21,22]){
  const dir=path.join(stateRoot,'agents',`smoke-${version}`,'agent');fs.mkdirSync(dir,{recursive:true});const file=path.join(dir,'openclaw-agent.sqlite');files.push(file)
  query(file,d=>{d.exec(fs.readFileSync(path.join(sdk,`test/fixtures/sqlite/openclaw-agent-schema-v${version}.sql`),'utf8'));d.exec(`PRAGMA user_version=${version}`);d.prepare("INSERT INTO schema_meta VALUES('primary','agent',?,?,'synthetic',1,1)").run(version,`smoke-${version}`)})
 }
 const sentinel=path.join(stateRoot,'encryption.key');fs.writeFileSync(sentinel,'synthetic-preserved-key\n',{mode:0o600});const sentinelHash=hash(sentinel)
 Object.assign(process.env,{OPENCLAW_STATE_DIR:stateRoot,HOME:root,USERPROFILE:root,OPENCLAW_HOME:root,OPENCLAW_CONFIG_PATH:path.join(root,'absent-config.json'),OPENCLAW_DEFER_SHELL_ENV_FALLBACK:'1'})
 const backend=await loadPinnedSchemaBackend(sdk)
 const options={stateRoot,operationRoot,inventory,writersStopped:true,conventionalInventoryComplete:true}
 const result=await migrateConventionalAgentSchemas(options,backend)
 const versions=files.map(f=>query(f,d=>d.prepare('PRAGMA user_version').get().user_version))
 const sharedVersion=query(shared,d=>d.prepare('PRAGMA user_version').get().user_version)
 const repeat=await migrateConventionalAgentSchemas(options,backend)
 const passed=result.status==='COMPLETE'&&versions.every(v=>v===24)&&sharedVersion===17&&hash(sentinel)===sentinelHash&&repeat.status==='COMPLETE'&&repeat.attempted===0
 output={fixture:'pinned-agent-schema',passed,result,repeat,versions,sharedVersion,keyPreserved:hash(sentinel)===sentinelHash}
 process.exitCode=passed?0:1
}catch(error){console.error(error);output={fixture:'pinned-agent-schema',passed:false,code:'STANDALONE_FAILURE'};process.exitCode=1}
finally{try{fs.rmSync(root,{recursive:true,force:true})}catch(error){console.error(error);output={fixture:'pinned-agent-schema',passed:false,code:'CLEANUP_UNCONFIRMED'};process.exitCode=1}}
console.log(JSON.stringify(output))
