// Developer synthetic tests only: no image, gateway, owner profile or session runner.
import test from 'node:test'
import assert from 'node:assert/strict'
import fs from 'node:fs'
import os from 'node:os'
import path from 'node:path'
import vm from 'node:vm'
import { createRequire } from 'node:module'
import { createHash } from 'node:crypto'
import { spawn } from 'node:child_process'
const require = createRequire(import.meta.url)
const sdk = process.env.CLAWMAX_TEST_OPENCLAW_ROOT
const entrypoint = process.env.CLAWMAX_TEST_RC105_ENTRYPOINT
const historical = process.env.CLAWMAX_TEST_SYNC_EXPECT === 'historical'
assert(sdk && entrypoint, 'Explicit task-owned pinned SDK and immutable entrypoint source are required')
const entrypointBytes = fs.readFileSync(entrypoint)
if(historical)assert.equal(createHash('sha256').update(entrypointBytes).digest('hex'), 'a41c9a4ba00a065bdcc934a0aed7ec720a7738fd47b5ae8fb480069de4afbcd8')
assert.equal(JSON.parse(fs.readFileSync(path.join(sdk,'package.json'))).version,'2026.9.7')
const syncSource = entrypointBytes.toString().split("node <<'NODE'\n")[1].split('\nNODE')[0]
const results=[]
const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms))
function groupExists(pid){try{process.kill(-pid,0);return true}catch(error){if(error.code==='ESRCH')return false;throw error}}
async function cleanupGroup(pid){
  for(const [signal,deadline] of [['SIGTERM',3000],['SIGKILL',2000]]){
    if(!groupExists(pid))return
    try{process.kill(-pid,signal)}catch(error){if(error.code!=='ESRCH')throw error}
    const end=Date.now()+deadline
    while(groupExists(pid)&&Date.now()<end)await delay(50)
  }
  assert(!groupExists(pid),'Owned synthetic validator group cleanup unconfirmed')
}
async function strictValidate(root,env){
  const child=spawn(process.execPath,[path.join(sdk,'openclaw.mjs'),'config','validate','--json'],{cwd:root,env,detached:true,stdio:['ignore','pipe','pipe']})
  let stdout='',stderr='',overflow=false,timedOut=false
  for(const [stream,name] of [[child.stdout,'out'],[child.stderr,'err']])stream.on('data',data=>{
    if(overflow)return
    if(name==='out')stdout+=data;else stderr+=data
    if(Buffer.byteLength(stdout)+Buffer.byteLength(stderr)>512*1024){overflow=true;try{process.kill(-child.pid,'SIGKILL')}catch{}}
  })
  const stop=()=>{try{process.kill(-child.pid,'SIGKILL')}catch{}}
  const killAfter=setTimeout(stop,65000)
  const timeout=setTimeout(()=>{timedOut=true;try{process.kill(-child.pid,'SIGTERM')}catch{}},60000)
  let status
  try{status=await new Promise((resolve,reject)=>{child.once('error',reject);child.once('exit',resolve)})}
  finally{clearTimeout(timeout);clearTimeout(killAfter);if(child.pid)await cleanupGroup(child.pid)}
  assert(!overflow&&!timedOut,'Synthetic validator exceeded fixed bounds')
  assert(status===0||status===1,'Unexpected synthetic validator exit')
  const start=stdout.indexOf('{')
  assert(start>=0,'Synthetic validator returned no JSON')
  const json=JSON.parse(stdout.slice(start))
  assert.equal(typeof json.valid,'boolean','Synthetic validator returned no validity result')
  assert.equal(status,json.valid?0:1)
  return {valid:json.valid,issues:json.issues||[],warnings:json.warnings||[]}
}
function fakePackage(dir,valid,renamed=false){
 fs.mkdirSync(path.join(dir,'node_modules'),{recursive:true})
 fs.writeFileSync(path.join(dir,'package.json'),JSON.stringify({name:renamed?'synthetic-cognee-owner-selection':'@cognee/cognee-openclaw',version:'0.0.0',type:'module',openclaw:{extensions:['./index.js']}}))
 fs.writeFileSync(path.join(dir,'index.js'),'export default {id:"cognee-openclaw",register(){}}\n')
 fs.writeFileSync(path.join(dir,'openclaw.plugin.json'),JSON.stringify({id:'cognee-openclaw',name:'Synthetic fixture',kind:'memory',...(valid?{configSchema:{type:'object',additionalProperties:false}}:{}),synthetic:true}))
 fs.symlinkSync(sdk,path.join(dir,'node_modules/openclaw'),'dir')
}
const variants=[]
for(const location of ['global','managed','receipt','explicit'])for(const valid of [true,false])for(const enabled of [true,false])variants.push({name:`${location} ${valid?'valid':'id-only'} ${enabled?'opt-in':'opt-out'}`,location,valid,enabled,slot:enabled})
variants.push({name:'renamed id-only global opt-in',location:'global',valid:false,renamed:true,enabled:true,slot:true})
variants.push({name:'fresh bundled default off',location:'none',valid:true,enabled:undefined,slot:false})
for(const variant of variants)test(variant.name,{timeout:140000},async()=>{
 const root=fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(),'rc105-synthetic-sync-')))
 try{
  const state=path.join(root,'.openclaw'),bundle=path.join(root,'bundle'),working=path.join(state,'openclaw.json')
  fs.mkdirSync(state);fs.mkdirSync(path.join(root,'workspace'));fs.mkdirSync(path.join(root,'tmp'));fs.mkdirSync(path.join(root,'cache'))
  const sentinels=[path.join(root,'workspace/owner.txt'),path.join(state,'encryption.key')]
  for(const file of sentinels)fs.writeFileSync(file,'synthetic-preserved-state\n',{mode:0o600})
  fakePackage(bundle,true)
  const project=path.join(state,'npm/projects/cognee-cognee-openclaw-a948ca46ff')
  const global=variant.location==='global'?path.join(state,'extensions/cognee-openclaw'):variant.location==='managed'?path.join(project,'node_modules/@cognee/cognee-openclaw'):path.join(root,'operator-plugin')
  if(variant.location!=='none')fakePackage(global,variant.valid,variant.renamed)
  if(variant.location==='managed')fs.writeFileSync(path.join(project,'package.json'),JSON.stringify({dependencies:{'@cognee/cognee-openclaw':'0.0.0'}}))
  const original={gateway:{mode:'local'},agents:{defaults:{workspace:path.join(root,'workspace')}},plugins:{...(variant.enabled===undefined?{}:{allow:['cognee-openclaw']}),load:{paths:variant.location==='explicit'?[global,bundle]:[bundle]},entries:variant.enabled===undefined?{}:{'cognee-openclaw':{enabled:variant.enabled}},...(variant.slot?{slots:{memory:'cognee-openclaw'}}:{})}}
  if(variant.location==='receipt')original.plugins.installs={'cognee-openclaw':{source:'path',installPath:global,sourcePath:global}}
  fs.writeFileSync(working,JSON.stringify(original),{mode:0o600})
  const env={PATH:path.dirname(process.execPath)+':/usr/bin:/bin',HOME:root,USERPROFILE:root,OPENCLAW_HOME:root,OPENCLAW_STATE_DIR:state,OPENCLAW_CONFIG_PATH:working,OPENCLAW_CONFIG_READONLY:'1',OPENCLAW_NO_RESPAWN:'1',OPENCLAW_DEFER_SHELL_ENV_FALLBACK:'1',NODE_DISABLE_COMPILE_CACHE:'1',XDG_CACHE_HOME:path.join(root,'cache'),TMPDIR:path.join(root,'tmp')}
  const before=await strictValidate(root,env)
  const originalManifest=variant.location!=='none'?fs.readFileSync(path.join(global,'openclaw.plugin.json')):undefined
  vm.runInNewContext(syncSource,{require,process:{env:{...env,HOST_CONFIG:path.join(root,'absent-host.json'),WORKING_CONFIG:working,STRICT_PLUGIN_POLICY:'true',CLAWMAX_BUNDLED_COGNEE_PATH:bundle}}},{timeout:5000})
  const synced=JSON.parse(fs.readFileSync(working,'utf8'))
  assert.equal(synced.plugins.entries['cognee-openclaw'].enabled,variant.enabled===undefined?false:variant.enabled,'Explicit allow selection and booleans must be preserved')
  const removesBundle=variant.location!=='none'&&(historical||variant.valid)
  assert.deepEqual(synced.plugins.load.paths,[...(variant.location==='explicit'?[global]:[]),...(removesBundle?[]:[bundle])])
  if(variant.location!=='none')assert(fs.readFileSync(path.join(global,'openclaw.plugin.json')).equals(originalManifest),'Installed synthetic manifest mutated')
  const after=await strictValidate(root,env)
  if(variant.location==='receipt'){
    // Legacy config receipts are rejected by this pinned SDK. Keep that error;
    // selector tests must never mistake identity checks for supported config.
    assert.equal(before.valid,false);assert.equal(after.valid,false)
    assert(after.issues.some(row=>row.path==='plugins'&&row.message.includes('installs')))
  }else if(variant.valid)assert.equal(after.valid,true,'Eligible selection stays valid')
  if(variant.location==='global'&&!variant.valid&&variant.enabled){
    assert.equal(before.valid,!!variant.renamed)
    assert.equal(after.valid,historical?false:before.valid)
    assert.equal(after.issues.some(row=>row.path==='plugins.slots.memory'),historical)
    if(!variant.renamed)assert(after.issues.some(row=>row.path==='plugins.entries.cognee-openclaw'&&row.message.includes('configSchema')),'Genuine manifest error must remain visible')
  }
  for(const file of sentinels)assert.equal(fs.readFileSync(file,'utf8'),'synthetic-preserved-state\n')
  assert.deepEqual(synced.gateway,original.gateway)
  assert.deepEqual(synced.agents,original.agents)
  assert.deepEqual(synced.plugins.installs,original.plugins.installs)
  const result={case:variant.name,preValid:before.valid,preIssues:before.issues.length,postValid:after.valid,postIssues:after.issues.length,memoryIssues:after.issues.filter(row=>row.path==='plugins.slots.memory').length}
  results.push(result);console.log(JSON.stringify(result))
 }finally{fs.rmSync(root,{recursive:true,force:true})}
})
test.after(()=>{if(process.env.CLAWMAX_TEST_RESULT_FILE)fs.writeFileSync(process.env.CLAWMAX_TEST_RESULT_FILE,JSON.stringify(results,null,2)+'\n')})
