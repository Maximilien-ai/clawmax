// Synthetic-only qualification of immutable RC87 export and RC102 import.
// No listening server, SDK/gateway, customer input or credentials.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict')
const {spawnSync,execFileSync}=require('node:child_process'),{Writable}=require('node:stream')
const script=__filename,phase=process.argv[2]
function put(root,name,text){const f=path.join(root,name);fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,text)}
function response(){return {statusCode:200,status(n){this.statusCode=n;return this},json(value){this.value=value;return this}}}
async function child(){
 const root=process.env.FIXTURE_ROOT,source=process.env.SOURCE_ROOT
 const pinned={"export": {"routes/workspaces.ts": "f412cc752cc0cf7c9eb714565d8a820911c4aa7386de7b022231b21f336446fb", "lib/workspace-export.ts": "753b1e65b2f708233d963888b9deafe18875a1e3905e57ba289096df371f81ce", "lib/zip-export.ts": "355068630827af58f026b310a67a0d39a1786fdb73c0217a7607cb99dca67067"}, "import": {"routes/workspaces.ts": "2ceb1e3abe8bf2d14b690258f0d264a05f3d06c757844453fd573622c73bebd1", "lib/workspace-import.ts": "a26bdb3e6ed9db11cc3fd0e3ae52614f9c9ee84e2e40a00ea8e963ebfbc5cf9b", "lib/archive-security.ts": "7c84c6ab1b912e0ddba93bfd85795711275b49a40e4ecc9bf615ab0d36544909", "lib/workspace-manager.ts": "794bec446bc377ea681108bbc8d9ffbb364855b36b94ab17da9c7dab2d33ad10"}}
 for(const [f,expected]of Object.entries(pinned[phase]))assert.equal(require('node:crypto').createHash('sha256').update(fs.readFileSync(path.join(source,'server',f))).digest('hex'),expected,'Immutable source mismatch')
 const router=require(path.join(source,'server/routes/workspaces.ts')).default
 const auth=require(path.join(source,'server/lib/github-auth.ts')).requireGitHubAuth
 const authenticate=token=>{let allowed=false;const res=response();auth({headers:token?{authorization:'Bearer '+token}:{},cookies:{},get(name){return this.headers[name.toLowerCase()]}},res,()=>{allowed=true});return {allowed,status:res.statusCode}}
 assert.equal(authenticate().status,401);assert.equal(authenticate('incorrect-synthetic').status,401);assert.equal(authenticate(process.env.DASHBOARD_TOKEN).allowed,true)
 const handler=(p,method)=>router.stack.find(l=>l.route?.path===p&&(!method||l.route.methods[method])).route.stack.at(-1).handle
 if(phase==='export'){
  const chunks=[],res=new Writable({write(chunk,encoding,cb){chunks.push(Buffer.from(chunk));cb()}})
  res.setHeader=()=>{};res.removeHeader=()=>{};res.status=()=>res;res.json=v=>{throw Error('Export refused')}
  await handler('/:id/export')({params:{id:'default'}},res)
  const zip=Buffer.concat(chunks);assert(zip.length>0);fs.writeFileSync(path.join(root,'export.zip'),zip)
  const names=JSON.parse(execFileSync('python3',['-c','import zipfile,json,sys;print(json.dumps(zipfile.ZipFile(sys.argv[1]).namelist()))',path.join(root,'export.zip')],{encoding:'utf8'}))
  assert(!names.some(n=>n.includes('OUTSIDE_HOME_SENTINEL')))
  const zipMode=Number(execFileSync('python3',['-c',"import zipfile,sys;z=zipfile.ZipFile(sys.argv[1]);print(next((e.external_attr>>16)&511 for e in z.infolist() if e.filename.endswith('/scripts/probe.sh')))",path.join(root,'export.zip')],{encoding:'utf8'}))
  assert.equal(zipMode,0o755,'Exporter records original executable mode')
  const cancelled=new Writable({write(chunk,encoding,cb){cb(Error('synthetic-client-cancel'))}})
  cancelled.setHeader=()=>{};cancelled.removeHeader=()=>{};cancelled.status=()=>cancelled;cancelled.json=()=>{}
  await handler('/:id/export')({params:{id:'default'}},cancelled)
  assert(cancelled.destroyed,'Cancelled response must settle destroyed')
  console.log(JSON.stringify({phase,archiveCreated:true,authCases:3,outsideHomeExcluded:true,cancelledStreamSettled:true}));return
 }
 const manager=require(path.join(source,'server/lib/workspace-manager.ts')).getWorkspaceManager()
 const initial=manager.loadRegistry().activeWorkspaceId
 const req={query:{targetName:'Recovered Synthetic',activate:'false'},body:fs.readFileSync(path.join(root,'export.zip'))}
 const res=response();await handler('/import-zip')(req,res)
 assert.equal(res.statusCode,200,JSON.stringify(res.value));assert.equal(res.value.ok,true)
 assert.equal(manager.loadRegistry().activeWorkspaceId,initial,'activate=false preserves selection')
 const dest=res.value.importedPath
 for(const name of ['AGENTS/reader/IDENTITY.md','ORG/GROUPS.md','SYSTEM/messages/groups/team.json','WORKFLOWS/executions/example/run.json','notes.txt','SYSTEM/workspace-dashboards.json','scripts/probe.sh'])assert.equal(fs.readFileSync(path.join(dest,name),'utf8'),fs.readFileSync(path.join(root,'source-workspace',name),'utf8'))
 for(const name of ['SYSTEM/.clawmax/secret.json','SYSTEM/integrations.secrets.json','.git/config'])assert(!fs.existsSync(path.join(dest,name)))
 delete process.env.CLAWMAX_TEST_WORKSPACE
 const messages=require(path.join(source,'server/lib/messages.ts'))
 const visible=await manager.withWorkspace(res.value.workspace.id,()=>messages.getMessages('group','team'))
 assert.equal(visible[0].content,'synthetic history','Imported workspace history is readable in its scoped context')
 const originalRead=fs.readdirSync;let inactiveScans=0
 fs.readdirSync=function(dir,...args){if(typeof dir==='string'&&path.resolve(dir).startsWith(dest+path.sep)&&path.resolve(dir).includes(path.sep+'WORKFLOWS'))inactiveScans++;return originalRead.call(this,dir,...args)}
 try{const scheduler=require(path.join(source,'server/lib/scheduler.ts'));scheduler.startScheduler({syncGatewayCron:false});scheduler.syncAllWorkflows({syncCronRegistrations:false});assert.equal(inactiveScans,0,'Public scheduler must not scan inactive imported workflows')}finally{fs.readdirSync=originalRead}
 const importedScriptMode=fs.statSync(path.join(dest,'scripts/probe.sh')).mode&0o777
 assert.equal(importedScriptMode,0o666&~process.umask(),'Importer uses extraction umask rather than archived executable mode')
 assert.equal(importedScriptMode&0o111,0)
 const leaked=['.env','nested/credentials.json','.openclaw/agents/legacy/agent/openclaw-agent.sqlite'].filter(name=>fs.existsSync(path.join(dest,name)))
 assert.equal(leaked.length,3,'Characterize archive-wide inclusion, not a redaction guarantee')
 assert(!fs.existsSync(path.join(process.env.HOME,'.openclaw/agents')),'No old runtime HOME restored')
 const again=response();await handler('/import-zip')(req,again);assert.equal(again.statusCode,500,'Duplicate destination must refuse')
 const active=response();await handler('/import-zip')({...req,query:{targetName:'Explicit Activation'}},active)
 assert.equal(active.value.ok,true);assert.equal(manager.loadRegistry().activeWorkspaceId,active.value.workspace.id,'Import activates by default')
 const {extractZipSecurely}=require(path.join(source,'server/lib/archive-security.ts'))
 let refused=0
 for(const name of ['traversal','symlink','duplicate','oversize','total','entries','backslash']){
  assert.throws(()=>extractZipSecurely(path.join(root,name+'.zip'),path.join(root,'rejected-'+name),{maxEntryBytes:32,maxTotalBytes:128,maxEntries:10}));refused++
 }
 const {resolveWorkspaceImportTarget}=require(path.join(source,'server/lib/workspace-import.ts'))
 assert.throws(()=>resolveWorkspaceImportTarget(path.join(root,'outside-home'),'unsafe'))
 const linked=path.join(process.env.HOME,'linked');fs.symlinkSync(root,linked,'dir');assert.throws(()=>resolveWorkspaceImportTarget(path.join(linked,'escaped'),'unsafe'))
 const listed=response();await handler('/')({},listed);assert(listed.value.workspaces.some(w=>w.id===res.value.workspace.id))
 const details=response();await handler('/:id','get')({params:{id:res.value.workspace.id}},details);assert.equal(details.value.workspace.id,res.value.workspace.id)
 const save=manager.saveRegistry;manager.saveRegistry=()=>{throw Error('synthetic-registry-save-failure')}
 const failed=response()
 try{await handler('/import-zip')({...req,query:{targetName:'Orphan Fixture',activate:'false'}},failed)}finally{manager.saveRegistry=save}
 assert.equal(failed.statusCode,500)
 const orphan=manager.loadRegistry().workspaces.find(w=>w.name==='Orphan Fixture');assert(orphan&&fs.existsSync(path.join(orphan.path,'notes.txt')))
 const durable=JSON.parse(fs.readFileSync(process.env.CLAWMAX_WORKSPACE_REGISTRY_PATH,'utf8'));assert(!durable.workspaces.some(w=>w.name==='Orphan Fixture'))
 assert(!fs.existsSync(path.join(root,'escape.txt')))
 console.log(JSON.stringify({phase,authCases:3,roundtripFiles:7,documentedExclusions:3,unfilteredSyntheticSensitivePaths:leaked.length,archiveRefusals:refused,workspaceHistoryReadable:true,executableModeLost:true,importedScriptMode,registryQueries:true,saveFailureLeavesOrphanAndInMemoryRegistration:true,inactiveSchedulerScans:inactiveScans,inactiveImport:true,defaultActivation:true,duplicateRefused:true}))
}
if(phase){child().catch(e=>{console.error(e);process.exitCode=1})}else{
 const root=fs.realpathSync(fs.mkdtempSync('/private/tmp/workspace-87-102-qualification-'))
 const sourceRoot=process.env.RC87_DASHBOARD_ROOT,targetRoot=process.env.RC102_DASHBOARD_ROOT,deps=process.env.QUALIFICATION_NODE_MODULES
 assert(sourceRoot&&targetRoot&&deps,'Explicit immutable-source snapshots/dependencies required')
 const workspace=path.join(root,'source-workspace');fs.mkdirSync(workspace)
 const data={
 'AGENTS/reader/IDENTITY.md':'# Identity\n- **Name:** Synthetic Reader\n',
 'ORG/GROUPS.md':'# Groups\n\n## Groups\n\n### team\n\n- **Description:** Synthetic\n', 'SYSTEM/messages/groups/team.json':'[{"content":"synthetic history"}]',
 'WORKFLOWS/executions/example/run.json':'{"inputs":{"apiKey":"SYNTHETIC_RUN_SECRET"},"status":"completed"}',
 'SYSTEM/workspace-dashboards.json':'{"version":"1.0.0","dashboards":[{"id":"fixture","title":"Synthetic","token":"SYNTHETIC_DASHBOARD_SHARE_TOKEN"}]}',
 'scripts/probe.sh':'#!/bin/sh\nprintf synthetic-only\n',
 'notes.txt':'synthetic workspace bytes\n','.git/config':'synthetic git secret',
 'SYSTEM/.clawmax/secret.json':'synthetic encrypted secret','SYSTEM/integrations.secrets.json':'synthetic integration secret',
 '.env':'SYNTHETIC_ENV_SECRET=yes','nested/credentials.json':'{"key":"SYNTHETIC_FILE_SECRET"}',
 '.openclaw/agents/legacy/agent/openclaw-agent.sqlite':'synthetic runtime bytes, not a database',
 }
 for(const [name,text]of Object.entries(data))put(workspace,name,text)
 fs.chmodSync(path.join(workspace,'scripts/probe.sh'),0o755)
 execFileSync('python3',['-c',`import zipfile,sys,stat,os
r=sys.argv[1]
for kind in ['traversal','symlink','duplicate','oversize','total','entries','backslash']:
 with zipfile.ZipFile(os.path.join(r,kind+'.zip'),'w') as z:
  if kind=='traversal': z.writestr('../escape.txt','x')
  elif kind=='symlink':
   i=zipfile.ZipInfo('root/link');i.create_system=3;i.external_attr=(stat.S_IFLNK|0o777)<<16;z.writestr(i,'../escape.txt')
  elif kind=='duplicate': z.writestr('root/a','a');z.writestr('root/a','b')
  elif kind=='total':
   for i in range(5): z.writestr('root/f'+str(i),'x'*32)
  elif kind=='entries':
   for i in range(11): z.writestr('root/f'+str(i),'')
  elif kind=='backslash': z.writestr('..'+chr(92)+'escape.txt','x')
  else: z.writestr('root/large','x'*33)
`,root],{stdio:'pipe'})
 for(const [mode,src]of [['export',sourceRoot],['import',targetRoot]]){
  const home=path.join(root,'home-'+mode),current=mode==='export'?workspace:path.join(root,'clean-workspace')
  fs.mkdirSync(home,{recursive:true});fs.mkdirSync(current,{recursive:true})
  if(mode==='export')put(home,'.openclaw/agents/old/agent/OUTSIDE_HOME_SENTINEL.sqlite','synthetic old HOME bytes')
  const registry=path.join(home,'.openclaw/dashboard-workspaces.json')
  put(home,'.openclaw/dashboard-workspaces.json',JSON.stringify({version:'1.0.0',activeWorkspaceId:'default',workspaces:[{id:'default',name:'Synthetic Workspace',path:current,createdAt:'2026-01-01',lastAccessedAt:'2026-01-01'}]}))
  const env={PATH:process.env.PATH,HOME:home,TMPDIR:root,NODE_ENV:'test',DASHBOARD_TOKEN:'synthetic-'+mode+'-token',BYPASS_OAUTH:'false',OPENCLAW_WORKSPACE:current,CLAWMAX_TEST_WORKSPACE:current,CLAWMAX_WORKSPACE_REGISTRY_PATH:registry,SOURCE_ROOT:src,FIXTURE_ROOT:root,NODE_PATH:deps,TS_NODE_COMPILER_OPTIONS:JSON.stringify({module:'commonjs',moduleResolution:'node',esModuleInterop:true,target:'es2022'})}
  const r=spawnSync(process.execPath,['-r',path.join(deps,'ts-node/register/transpile-only'),script,mode],{cwd:src,env,encoding:'utf8',timeout:60000,maxBuffer:2*1024*1024})
  fs.writeFileSync(path.join(root,mode+'.log'),(r.stdout||'')+(r.stderr||''));console.log(JSON.stringify({phase:mode,exit:r.status,signal:r.signal,log:path.join(root,mode+'.log')}));if(r.status!==0){process.exitCode=1;break}
 }
 console.log('Synthetic evidence retained: '+root)
}
