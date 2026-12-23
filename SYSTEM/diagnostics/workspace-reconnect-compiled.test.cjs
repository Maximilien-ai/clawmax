// Disposable fresh-HOME compiled-helper qualification. Parent env is not inherited.
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict'),crypto=require('node:crypto'),{spawnSync}=require('node:child_process')
if(!process.argv[2]){
 const compiled=process.env.RC102_COMPILED_SERVER_ROOT;assert(compiled)
 const root=fs.realpathSync(fs.mkdtempSync('/private/tmp/compiled-workspace-reconnect-'))
 const result=spawnSync(process.execPath,[__filename,'fixture'],{cwd:path.dirname(compiled),env:{PATH:process.env.PATH,FIXTURE_ROOT:root,RC102_COMPILED_SERVER_ROOT:compiled,NODE_ENV:'test',HOME:root,DASHBOARD_TOKEN:'synthetic-unused-token'},encoding:'utf8',timeout:60000,maxBuffer:2*1024*1024})
 fs.writeFileSync(path.join(root,'fixture.log'),(result.stdout||'')+(result.stderr||''));console.log(JSON.stringify({fixtureExit:result.status,log:path.join(root,'fixture.log')}));process.exitCode=result.status===0?0:1
}else{
 const root=process.env.FIXTURE_ROOT,home=path.join(root,'home'),workspace=path.join(root,'workspace'),base=path.join(root,'baseline'),server=process.env.RC102_COMPILED_SERVER_ROOT
 function put(f,text){fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,text)}
 const config=path.join(home,'.openclaw/openclaw.json'),model='openai/gpt-4.1-mini'
 const initial={gateway:{auth:{token:'synthetic-fresh-gateway'}},tools:{deny:['synthetic-denied-tool']},agents:{ownership:'explicit',defaults:{model:{primary:model},models:{[model]:{}}},entries:{baseline:{workspace:base,agentDir:path.join(home,'.openclaw/agents/baseline/agent'),model,skills:[]}}}}
 put(config,JSON.stringify(initial));fs.mkdirSync(base,{recursive:true})
 put(path.join(home,'.openclaw/dashboard-workspaces.json'),JSON.stringify({version:'1.0.0',activeWorkspaceId:'default',workspaces:[{id:'default',name:'Baseline',path:base},{id:'restored',name:'Restored',path:workspace}]}))
 for(const [name,text]of Object.entries({'IDENTITY.md':'# Identity\n- **Name:** Synthetic Reader\n','SOUL.md':'# Soul\nSynthetic instructions\n','TOOLS.md':'# Tools\nSynthetic instructions\n'}))put(path.join(workspace,'AGENTS/reader',name),text)
 put(path.join(home,'.openclaw/skills/synthetic-note/SKILL.md'),'---\nname: synthetic-note\ndescription: synthetic fixture\n---\n# Synthetic\n')
 Object.assign(process.env,{HOME:home,USERPROFILE:home,OPENCLAW_STATE_DIR:path.join(home,'.openclaw'),OPENCLAW_CONFIG_PATH:config,OPENCLAW_WORKSPACE:base,CLAWMAX_WORKSPACE_REGISTRY_PATH:path.join(home,'.openclaw/dashboard-workspaces.json'),CLAWMAX_REPO_ROOT:root,OPENCLAW_SKILLS_DIR:path.join(home,'.openclaw/skills')})
 const cp=require('node:child_process'),net=require('node:net'),http=require('node:http'),https=require('node:https');let execAttempts=0,networkAttempts=0;const commandKinds=new Set()
 for(const name of ['exec','execSync','execFile','execFileSync','spawn','spawnSync','fork'])cp[name]=(command)=>{execAttempts++;commandKinds.add(path.basename(String(command)).split(' ')[0]);throw Error('unexpected child execution')}
 for(const [obj,names]of [[net,['connect','createConnection']],[http,['request','get']],[https,['request','get']]])for(const n of names)obj[n]=()=>{networkAttempts++;throw Error('unexpected network')}
 fs.mkdirSync(path.join(root,'SYSTEM/schemas'),{recursive:true});for(const name of fs.readdirSync(path.resolve(server,'../../../schemas'))){const from=path.join(path.resolve(server,'../../../schemas'),name);if(name.endsWith('.json')&&fs.lstatSync(from).isFile())fs.copyFileSync(from,path.join(root,'SYSTEM/schemas',name))}
 const {prepareWorkspaceAgent}=require('../maintenance/workspace-reconnect-offline.cjs')
 const hash=()=>crypto.createHash('sha256').update(fs.readFileSync(config)).digest('hex')
 const options={candidateHome:home,workspacePath:workspace,workspaceId:'restored',compiledServerRoot:server,expectedConfigDigest:hash(),skillArtifactDigests:{'synthetic-note':crypto.createHash('sha256').update(fs.readFileSync(path.join(home,'.openclaw/skills/synthetic-note/SKILL.md'))).digest('hex')},plan:{id:'reader',runtime:'openclaw',model,backup:'none',selection:'manual',preference:'balanced',skills:['synthetic-note']}}
 ;(async()=>{
  let custodyChecks=0;const custody={assertOwned(){custodyChecks++}}
  const registrySelector=process.env.CLAWMAX_WORKSPACE_REGISTRY_PATH
  const outside=path.join(root,'outside-registry');fs.mkdirSync(outside)
  fs.copyFileSync(registrySelector,path.join(outside,'registry.json'))
  fs.symlinkSync(outside,path.join(home,'registry-link'),'dir')
  const identityBefore=fs.readFileSync(path.join(workspace,'AGENTS/reader/IDENTITY.md'),'utf8')
  let registryRefusals=0
  for(const selector of [home+'/../outside-registry/registry.json',path.join(home,'registry-link/registry.json')]){
   process.env.CLAWMAX_WORKSPACE_REGISTRY_PATH=selector
   const read=fs.readFileSync;let escapedReads=0
   fs.readFileSync=function(file,...args){if(String(file)===selector){escapedReads++;throw Error('synthetic escaped registry read')}return read.call(this,file,...args)}
   let refused
   try{refused=await prepareWorkspaceAgent(options,custody)}finally{fs.readFileSync=read;process.env.CLAWMAX_WORKSPACE_REGISTRY_PATH=registrySelector}
   assert.equal(refused.status,'REFUSED');assert.equal(refused.code,'PATH_REFUSED');assert.equal(escapedReads,0)
   assert.equal(hash(),options.expectedConfigDigest);assert(!fs.existsSync(path.join(home,'.openclaw/agents/reader')))
   assert.equal(fs.readFileSync(path.join(workspace,'AGENTS/reader/IDENTITY.md'),'utf8'),identityBefore)
   registryRefusals++
  }
  const dangling=path.join(home,'.openclaw/agents/reader');fs.mkdirSync(path.dirname(dangling),{recursive:true});fs.symlinkSync(path.join(root,'never-created-target'),dangling,'dir')
  let danglingResult
  try{danglingResult=await prepareWorkspaceAgent(options,custody)}finally{fs.unlinkSync(dangling)}
  assert.equal(danglingResult.status,'REFUSED');assert.equal(danglingResult.code,'ID_CONFLICT')
  assert.equal(hash(),options.expectedConfigDigest);assert.equal(fs.readFileSync(path.join(workspace,'AGENTS/reader/IDENTITY.md'),'utf8'),identityBefore)
  assert(!fs.existsSync(path.join(root,'never-created-target')))
  const missing=await prepareWorkspaceAgent({...options,plan:{...options.plan,model:undefined}},custody);assert.equal(missing.status,'RECONNECT_REQUIRED');assert.equal(hash(),options.expectedConfigDigest)
  const missingArtifact=await prepareWorkspaceAgent({...options,skillArtifactDigests:{}},custody);assert.equal(missingArtifact.status,'REFUSED');assert.equal(hash(),options.expectedConfigDigest)
  const blockedModel=await prepareWorkspaceAgent({...options,plan:{...options.plan,model:'openai/not-in-catalog'}},custody);assert.equal(blockedModel.code,'MODEL_RECONNECT_REQUIRED');assert.equal(hash(),options.expectedConfigDigest)
  let ownershipCalls=0;const lost=await prepareWorkspaceAgent(options,{assertOwned(){if(++ownershipCalls>1)throw Error('synthetic custody lost')}});assert.equal(lost.status,'REFUSED');assert.equal(hash(),options.expectedConfigDigest)
  const result=await prepareWorkspaceAgent(options,custody);console.log(JSON.stringify({result,execAttempts,commandKinds:[...commandKinds],networkAttempts,custodyChecks}))
  assert.equal(result.status,'PREPARED_RECONNECT_REQUIRED');assert.equal(result.workingAgents,0);assert.equal(execAttempts,0,'Pure compiled primitives must attempt no subprocess');assert.equal(networkAttempts,0)
  const before=hash();const collision=await prepareWorkspaceAgent({...options,expectedConfigDigest:before},custody);assert.equal(collision.code,'ID_CONFLICT');assert.equal(hash(),before)
  const saved=JSON.parse(fs.readFileSync(config));assert.deepEqual(saved.agents.defaults,initial.agents.defaults);assert.deepEqual(saved.agents.entries.baseline,initial.agents.entries.baseline);assert.deepEqual(saved.gateway,initial.gateway);assert.deepEqual(saved.tools,initial.tools)
  const identity=fs.readFileSync(path.join(home,'.openclaw/agents/reader/agent/IDENTITY.md'),'utf8');assert(identity.includes(model));assert(identity.includes('openclaw'))
  assert(!fs.existsSync(path.join(home,'.openclaw/agents/reader/agent/openclaw-agent.sqlite')));for(const name of ['index.js','lib/openclaw-agent-transfer.js','lib/skills.js','lib/workspace.js','lib/gateway-rpc.js'])assert(!require.cache[path.join(server,name)],'No eager high-level imports')
  console.log(JSON.stringify({compiledHelperImported:true,appStarted:false,gatewayStarted:false,explicitModelSkills:true,registryRefusals,danglingIdRefusedBeforeWrite:true,existingIdRefused:true,defaultsOtherRecordsPreserved:true,oldSqliteCopied:false,workingAgents:0,operationalReady:false,blockedChildAttempts:execAttempts}))
 })().catch(e=>{console.error(e);process.exitCode=1})
}
