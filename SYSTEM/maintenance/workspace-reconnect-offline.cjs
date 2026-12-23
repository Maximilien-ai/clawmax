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
  if(!before||typeof before!=='object'||Array.isArray(before)||before.$include||!before.agents?.entries||typeof before.agents.entries!=='object'||Array.isArray(before.agents.entries)||before.agents.list)fail('CONFIG_SHAPE_REFUSED')
  if(Object.hasOwn(before.agents.entries,id))fail('ID_CONFLICT')
  const agentPath=path.join(workspace,'AGENTS',id);directory(path.join(workspace,'AGENTS'));directory(agentPath)
  for(const name of ['IDENTITY.md','SOUL.md','TOOLS.md'])regular(path.join(agentPath,name))
  // Any existing directory entry is a conflict, including dangling symlinks.
  try{fs.lstatSync(path.join(home,'.openclaw/agents',id));fail('ID_CONFLICT')}catch(e){if(e.code!=='ENOENT')throw e}
  const otherRecords=JSON.stringify(before.agents.entries),defaults=JSON.stringify(before.agents.defaults),gateway=JSON.stringify(before.gateway)
  const unrelated=c=>{const top={...c};delete top.agents;delete top.meta;const agentFields={...c.agents};delete agentFields.entries;return JSON.stringify({top,agentFields})};const protectedBefore=unrelated(before)
  const registryPath=process.env.CLAWMAX_WORKSPACE_REGISTRY_PATH
  if(typeof registryPath!=='string'||!path.isAbsolute(registryPath)||path.normalize(registryPath)!==registryPath||path.resolve(registryPath)!==registryPath)fail('PATH_REFUSED')
  const relativeRegistry=path.relative(home,registryPath)
  if(!relativeRegistry||relativeRegistry==='..'||relativeRegistry.startsWith('..'+path.sep)||path.isAbsolute(relativeRegistry))fail('PATH_REFUSED')
  // Validate each ancestor without following an intermediate link outside HOME.
  let registryParent=home
  for(const part of path.dirname(relativeRegistry).split(path.sep).filter(p=>p&&p!=='.')){
   registryParent=path.join(registryParent,part)
   const stat=fs.lstatSync(registryParent)
   if(!stat.isDirectory()||stat.isSymbolicLink())fail('PATH_REFUSED')
  }
  regular(registryPath)
  if(fs.realpathSync(registryPath)!==registryPath)fail('PATH_REFUSED')
  const registry=JSON.parse(fs.readFileSync(registryPath,'utf8'))
  if(!registry.workspaces?.some(r=>r.id===options.workspaceId&&r.path===workspace))fail('WORKSPACE_BINDING_REFUSED')
  const models=require(path.join(server,'lib/agent-model.js'))
  const configWriter=require(path.join(server,'lib/openclaw-config.js'))
  const policy=require(path.join(server,'lib/agent-model-policy.js'))
  if(digest(config)!==options.expectedConfigDigest)fail('IMPORT_SIDE_EFFECT')
  const artifacts=options.skillArtifactDigests||{}
  for(const skill of p.skills){const dir=path.join(home,'.openclaw/skills',skill);directory(dir);const file=path.join(dir,'SKILL.md');regular(file);if(digest(file)!==artifacts[skill])fail('SKILL_ARTIFACT_UNAVAILABLE')}
  if(!Object.hasOwn(before.agents.defaults?.models||{},p.model)||(before.agents.defaults?.model?.fallbacks?.length||0)>0)fail('MODEL_RECONNECT_REQUIRED')
  const targetDir=path.join(home,'.openclaw/agents',id,'agent')
  const entry={name:id,workspace:agentPath,agentDir:targetDir,model:p.model,skills:[...p.skills]}
  try{policy.assertAgentModelPolicy(before,entry,[p.model])}catch{fail('MODEL_POLICY_REFUSED')}
  const markdown=fs.readdirSync(agentPath).filter(n=>n.endsWith('.md'))
  if(markdown.length>64)fail('FILE_REFUSED')
  for(const name of markdown)regular(path.join(agentPath,name))
  const parent=path.join(home,'.openclaw/agents')
  try{fs.lstatSync(parent);directory(parent)}catch(e){if(e.code!=='ENOENT')throw e}
  custody.assertOwned()
  if(digest(config)!==options.expectedConfigDigest)fail('CONFIG_CHANGED')
  attempted=true
   let identity=fs.readFileSync(path.join(agentPath,'IDENTITY.md'),'utf8')
   identity=models.upsertAgentModelInIdentityContent(identity,p.model)
   identity=models.upsertAgentBackupModelInIdentityContent(identity,undefined)
   identity=models.upsertAgentModelFitInIdentityContent(identity,{selectionMode:p.selection,preference:p.preference})
   identity=models.upsertAgentRuntimeInIdentityContent(identity,p.runtime)
   fs.writeFileSync(path.join(agentPath,'IDENTITY.md'),identity)
   custody.assertOwned();fs.mkdirSync(targetDir,{recursive:true,mode:0o700})
   for(const name of markdown)fs.copyFileSync(path.join(agentPath,name),path.join(targetDir,name),fs.constants.COPYFILE_EXCL)
   custody.assertOwned()
   if(digest(config)!==options.expectedConfigDigest)fail('CONFIG_CHANGED')
   const next=JSON.parse(JSON.stringify(before));next.agents.entries[id]=entry
   configWriter.writeDashboardManagedOpenClawConfig(config,next,'offline workspace reconnect')
   custody.assertOwned()
   const after=JSON.parse(fs.readFileSync(config,'utf8')),registered=after.agents?.entries?.[id]
   if(!registered||registered.workspace!==agentPath||registered.agentDir!==targetDir||registered.model!==p.model||JSON.stringify(registered.skills)!==JSON.stringify(p.skills))fail('POSTCONDITION_FAILED')
   const rest={...after.agents.entries};delete rest[id]
   if(unrelated(after)!==protectedBefore||JSON.stringify(rest)!==otherRecords||JSON.stringify(after.agents.defaults)!==defaults||JSON.stringify(after.gateway)!==gateway)fail('UNRELATED_CONFIG_CHANGED')
   return {status:'PREPARED_RECONNECT_REQUIRED',code:'POLICY_AND_CREDENTIALS_UNRESOLVED',prepared:1,workingAgents:0,policy:'unresolved',credentials:'owner_reconnect'}
 }catch(e){return {status:attempted?'PARTIAL_HELD':'REFUSED',code:e.fixedCode||'HELPER_OR_IO_REFUSAL',prepared:0,workingAgents:0}}
}
