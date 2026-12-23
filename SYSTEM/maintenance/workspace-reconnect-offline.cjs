// Private source-only library, NOT a runtime operation/HTTP route.
// Caller must prove exclusive offline candidate custody; assertions are not proof.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto')
const digest=f=>crypto.createHash('sha256').update(fs.readFileSync(f)).digest('hex')
const fail=code=>{const e=Error(code);e.fixedCode=code;throw e}
function directory(root){if(!path.isAbsolute(root)||fs.realpathSync(root)!==root)fail('PATH_REFUSED');let cur=path.parse(root).root;for(const s of path.relative(cur,root).split(path.sep).filter(Boolean)){cur=path.join(cur,s);const st=fs.lstatSync(cur);if(!st.isDirectory()||st.isSymbolicLink())fail('PATH_REFUSED')}return root}
function regular(file){const s=fs.lstatSync(file);if(!s.isFile()||s.isSymbolicLink()||s.nlink!==1||s.size>4*1024*1024)fail('FILE_REFUSED')}
exports.prepareWorkspaceAgent=async function(options,custody){
 let attempted=false
 try{
  if(!custody||typeof custody.assertOwned!=='function')fail('CUSTODY_REQUIRED');custody.assertOwned()
  const home=directory(options.candidateHome),workspace=directory(options.workspacePath),server=directory(options.compiledServerRoot)
  if(process.env.HOME!==home||process.env.OPENCLAW_CONFIG_PATH!==path.join(home,'.openclaw/openclaw.json')||process.env.OPENCLAW_STATE_DIR!==path.join(home,'.openclaw')||process.env.CLAWMAX_TEST_WORKSPACE)fail('ENVIRONMENT_REFUSED')
  const p=options.plan,id=p?.id
  if(!/^[a-z][a-z0-9_-]{0,63}$/.test(id||''))fail('ID_REFUSED')
  if(p.runtime!=='openclaw'||typeof p.model!=='string'||!p.model||!Array.isArray(p.skills)||p.backup!=='none'||!['manual','auto'].includes(p.selection)||!['quality','balanced','cost'].includes(p.preference))return {status:'RECONNECT_REQUIRED',code:'EXPLICIT_SETTINGS_REQUIRED',prepared:0,workingAgents:0}
  if(p.skills.length>128||p.skills.some(s=>typeof s!=='string'||!/^[a-z0-9][a-z0-9_-]*$/.test(s))||new Set(p.skills).size!==p.skills.length)fail('SKILLS_REFUSED')
  directory(path.join(home,'.openclaw'))
  const config=path.join(home,'.openclaw/openclaw.json');regular(config)
  if(digest(config)!==options.expectedConfigDigest)fail('CONFIG_CHANGED')
  const before=JSON.parse(fs.readFileSync(config,'utf8'))
  if(!before||typeof before!=='object'||before.$include||!before.agents?.entries||before.agents.list)fail('CONFIG_SHAPE_REFUSED')
  if(Object.hasOwn(before.agents.entries,id))fail('ID_CONFLICT')
  const agentPath=path.join(workspace,'AGENTS',id);directory(path.join(workspace,'AGENTS'));directory(agentPath)
  for(const name of ['IDENTITY.md','SOUL.md','TOOLS.md'])regular(path.join(agentPath,name))
  if(fs.existsSync(path.join(home,'.openclaw/agents',id)))fail('ID_CONFLICT')
  const otherRecords=JSON.stringify(before.agents.entries),defaults=JSON.stringify(before.agents.defaults),gateway=JSON.stringify(before.gateway)
  const unrelated=c=>{const top={...c};delete top.agents;delete top.meta;const agentFields={...c.agents};delete agentFields.entries;return JSON.stringify({top,agentFields})};const protectedBefore=unrelated(before)
  const transfer=require(path.join(server,'lib/openclaw-agent-transfer.js')),models=require(path.join(server,'lib/agent-model.js')),skills=require(path.join(server,'lib/skills.js'))
  const manager=require(path.join(server,'lib/workspace-manager.js')).getWorkspaceManager()
  const record=manager.getWorkspace(options.workspaceId)
  if(!record||record.path!==workspace)fail('WORKSPACE_BINDING_REFUSED')
  if(digest(config)!==options.expectedConfigDigest)fail('IMPORT_SIDE_EFFECT')
  return await manager.withWorkspace(options.workspaceId,async()=>{
   custody.assertOwned()
   const current=JSON.parse(fs.readFileSync(config,'utf8'));if(Object.hasOwn(current.agents?.entries||{},id))fail('ID_CONFLICT')
   if(!skills.validateSkills(p.skills).valid)fail('SKILL_ARTIFACT_UNAVAILABLE')
   if(digest(config)!==options.expectedConfigDigest)fail('CONFIG_CHANGED')
   attempted=true
   let identity=fs.readFileSync(path.join(agentPath,'IDENTITY.md'),'utf8')
   identity=models.upsertAgentModelInIdentityContent(identity,p.model)
   identity=models.upsertAgentBackupModelInIdentityContent(identity,undefined)
   identity=models.upsertAgentModelFitInIdentityContent(identity,{selectionMode:p.selection,preference:p.preference})
   identity=models.upsertAgentRuntimeInIdentityContent(identity,p.runtime)
   fs.writeFileSync(path.join(agentPath,'IDENTITY.md'),identity)
   custody.assertOwned();transfer.exportAgentToOpenClaw(id,undefined,{includeSkills:false,includeMemberships:false});custody.assertOwned()
   if(!models.updateAgentModelInConfigFile(config,id,p.model,{workspacePath:agentPath,authorizePolicy:false}).ok)fail('MODEL_RECONNECT_REQUIRED')
   custody.assertOwned();skills.setAgentSkills(id,p.skills);custody.assertOwned()
   const after=JSON.parse(fs.readFileSync(config,'utf8')),registered=after.agents?.entries?.[id]
   if(!registered||registered.workspace!==agentPath||registered.agentDir!==path.join(home,'.openclaw/agents',id,'agent')||registered.model!==p.model||JSON.stringify(registered.skills)!==JSON.stringify(p.skills))fail('POSTCONDITION_FAILED')
   const rest={...after.agents.entries};delete rest[id]
   if(unrelated(after)!==protectedBefore||JSON.stringify(rest)!==otherRecords||JSON.stringify(after.agents.defaults)!==defaults||JSON.stringify(after.gateway)!==gateway)fail('UNRELATED_CONFIG_CHANGED')
   return {status:'PREPARED_RECONNECT_REQUIRED',code:'POLICY_AND_CREDENTIALS_UNRESOLVED',prepared:1,workingAgents:0,policy:'unresolved',credentials:'owner_reconnect'}
  })
 }catch(e){return {status:attempted?'PARTIAL_HELD':'REFUSED',code:e.fixedCode||'HELPER_OR_IO_REFUSAL',prepared:0,workingAgents:0}}
}
