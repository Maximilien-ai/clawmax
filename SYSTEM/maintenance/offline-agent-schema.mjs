// Source-only adapter. The owning execution envelope must stop noncooperating
// writers, deny networking and confine filesystem writes. No CLI dispatch.
import fs from 'node:fs'
import path from 'node:path'
import { createHash } from 'node:crypto'
import { DatabaseSync } from 'node:sqlite'
export const SDK_SOURCE = 'c074824a27c96d3983043f9eeb33823cd1772d8c'
const hash = value => createHash('sha256').update(value).digest('hex')
const tables = ['session_nodes','session_windows','transcript_events','memory_index_chunks','memory_embedding_cache']
class Refusal extends Error { constructor(code) { super(code); this.code=code } }
const refuse = code => { throw new Refusal(code) }
function checked(file, kind, optional=false) {
  let s
  try { s=fs.lstatSync(file) } catch(e) { if(optional&&e.code==='ENOENT')return; refuse('INPUT_UNAVAILABLE') }
  if(s.isSymbolicLink() || (kind==='file' ? !s.isFile()||s.nlink!==1 : !s.isDirectory()))refuse('PATH_REFUSED')
  return s
}
function rootPath(root) {
  if(typeof root!=='string'||!path.isAbsolute(root))refuse('PATH_REFUSED')
  let cursor=path.parse(root).root
  for(const part of path.relative(cursor,root).split(path.sep).filter(Boolean)){cursor=path.join(cursor,part);checked(cursor,'dir')}
  if(fs.realpathSync(root)!==root)refuse('PATH_REFUSED')
  return root
}
const identity = s => `${s.dev}:${s.ino}`
function storeFiles(file) { return [file,`${file}-wal`,`${file}-shm`,`${file}-journal`] }
function fileProof(file) {
  const entries=[];let totalBytes=0
  for(const f of storeFiles(file)) {
    const s=checked(f,'file',f!==file)
    if(!s)continue
    totalBytes+=s.size
    if(totalBytes>256*1024*1024)refuse('INPUT_BOUND')
    const fd=fs.openSync(f,fs.constants.O_RDONLY|fs.constants.O_NOFOLLOW),digest=createHash('sha256'),chunk=Buffer.alloc(65536)
    try{
      if(identity(fs.fstatSync(fd))!==identity(s))refuse('INPUT_CHANGED')
      let n;while((n=fs.readSync(fd,chunk,0,chunk.length,null))>0)digest.update(chunk.subarray(0,n))
      const end=fs.fstatSync(fd)
      if(identity(s)!==identity(end)||s.size!==end.size||s.mtimeMs!==end.mtimeMs)refuse('INPUT_CHANGED')
    }finally{fs.closeSync(fd)}
    if(identity(checked(f,'file'))!==identity(s))refuse('INPUT_CHANGED')
    entries.push([path.basename(f),identity(s),digest.digest('hex')])
  }
  return { id:identity(checked(file,'file')), bytes:hash(JSON.stringify(entries)) }
}
function inspect(file,scratch,validate) {
  const before=fileProof(file)
  const dir=fs.mkdtempSync(path.join(scratch,'read-'))
  try {
    const copy=path.join(dir,'store.sqlite')
    fs.copyFileSync(file,copy,fs.constants.COPYFILE_EXCL)
    // Only committed SQLite WAL bytes accompany the owned inspection copy.
    if(checked(`${file}-wal`,'file',true))fs.copyFileSync(`${file}-wal`,`${copy}-wal`,fs.constants.COPYFILE_EXCL)
    if(checked(`${file}-journal`,'file',true))refuse('JOURNAL_REQUIRES_REVIEW')
    if(fileProof(file).bytes!==before.bytes)refuse('INPUT_CHANGED')
    const db=new DatabaseSync(copy)
    try {
      const meta=db.prepare("SELECT role,agent_id,schema_version FROM schema_meta WHERE meta_key='primary'").get()
      const version=db.prepare('PRAGMA user_version').get().user_version
      if(!meta||meta.schema_version!==version)refuse('METADATA_REFUSED')
      const integrity=db.prepare('PRAGMA quick_check').all()
      if(integrity.length!==1||integrity[0].quick_check!=='ok')refuse('INTEGRITY_REFUSED')
      if(meta.role==='agent'&&[21,22].includes(version)&&validate){try{validate(db,version)}catch{refuse('HISTORICAL_SCHEMA_REFUSED')}}
      const counts={}
      if(meta.role==='agent')for(const table of tables)counts[table]=db.prepare(`SELECT count(*) AS n FROM ${table}`).get().n
      return {...before,version,owner:meta.agent_id,role:meta.role,counts}
    } finally {db.close()}
  } finally {fs.rmSync(dir,{recursive:true,force:true})}
}
function save(file,value) {
  const tmp=`${file}.pending`
  const fd=fs.openSync(tmp,'wx',0o600)
  try {fs.writeFileSync(fd,JSON.stringify(value));fs.fsyncSync(fd)}finally{fs.closeSync(fd)}
  fs.renameSync(tmp,file)
  const dir=fs.openSync(path.dirname(file),'r');try{fs.fsyncSync(dir)}finally{fs.closeSync(dir)}
}
const sameCounts=(a,b)=>JSON.stringify(a)===JSON.stringify(b)
function inventoryOf(stateRoot,inventory) {
  if(!Array.isArray(inventory)||!inventory.length||inventory.length>128)refuse('INVENTORY_REFUSED')
  if(new Set(inventory).size!==inventory.length||inventory.some(id=>typeof id!=='string'||!/^[-a-z0-9_]{1,64}$/.test(id)))refuse('INVENTORY_REFUSED')
  const agents=path.join(stateRoot,'agents');checked(agents,'dir')
  const found=[]
  for(const entry of fs.readdirSync(agents,{withFileTypes:true})) {
    if(entry.isSymbolicLink())refuse('PATH_REFUSED')
    if(!entry.isDirectory())continue
    const dir=path.join(agents,entry.name,'agent')
    if(!checked(dir,'dir',true))continue
    if(checked(path.join(dir,'openclaw-agent.sqlite'),'file',true))found.push(entry.name)
  }
  if(JSON.stringify(found.sort())!==JSON.stringify([...inventory].sort()))refuse('INVENTORY_REFUSED')
  return inventory.map(id=>({id,file:path.join(agents,id,'agent','openclaw-agent.sqlite')}))
}
export async function migrateConventionalAgentSchemas(options,backend) {
  let completed=0,attempted=0,total=0,ledger,scratch,ledgerFile,sharedVersion
  try {
    if(backend.source!==SDK_SOURCE)refuse('SOURCE_REFUSED')
    const stateRoot=rootPath(options.stateRoot),operationRoot=rootPath(options.operationRoot)
    if(operationRoot===stateRoot||operationRoot.startsWith(stateRoot+path.sep)||stateRoot.startsWith(operationRoot+path.sep))refuse('PATH_REFUSED')
    const opStat=checked(operationRoot,'dir')
    if((opStat.mode&0o077)!==0||opStat.uid!==process.getuid())refuse('OPERATION_ROOT_REFUSED')
    if(options.writersStopped!==true||options.conventionalInventoryComplete!==true)refuse('ADMISSION_REQUIRED')
    if(process.env.OPENCLAW_STATE_DIR!==stateRoot)refuse('ENVIRONMENT_REFUSED')
    const stores=inventoryOf(stateRoot,options.inventory);total=stores.length
    checked(path.join(stateRoot,'state'),'dir')
    const shared=path.join(stateRoot,'state/openclaw.sqlite')
    checked(shared,'file')
    for(const f of [shared,...stores.map(s=>s.file)])for(const side of storeFiles(f))checked(side,'file',side!==f)
    const allIds=[shared,...stores.map(s=>s.file)].map(f=>identity(checked(f,'file')))
    if(new Set(allIds).size!==allIds.length)refuse('PATH_REFUSED')
    scratch=fs.mkdtempSync(path.join(operationRoot,'scratch-'))
    ledgerFile=path.join(operationRoot,'ledger.json')
    const binding=hash(JSON.stringify({source:SDK_SOURCE,stateRoot,rootId:identity(checked(stateRoot,'dir')),inventory:options.inventory}))
    const previous=checked(ledgerFile,'file',true)
    if(previous){
      if(previous.size>1024*1024)refuse('LEDGER_REFUSED')
      ledger=JSON.parse(fs.readFileSync(ledgerFile,'utf8'))
      if(ledger.binding!==binding||ledger.format!==1||!Array.isArray(ledger.stores)||ledger.stores.length!==total)refuse('LEDGER_REFUSED')
    }
    // Entire batch is inspected before any SDK maintenance/state mutation.
    const sharedBefore=inspect(shared,scratch)
    if(sharedBefore.role!=='global'||![17,19].includes(sharedBefore.version))refuse('SHARED_SCHEMA_REFUSED')
    sharedVersion=sharedBefore.version
    const before=stores.map(s=>inspect(s.file,scratch,backend.validateHistorical))
    for(let i=0;i<total;i++) {
      const b=before[i],prior=ledger?.stores[i]
      if(b.role!=='agent'||b.owner!==stores[i].id)refuse('METADATA_REFUSED')
      if(prior) {
        if(prior.id!==b.id||![21,22,24].includes(b.version)||!sameCounts(prior.counts,b.counts))refuse('RESUME_REFUSED')
        if(b.version!==24&&(prior.bytes!==b.bytes||prior.version!==b.version))refuse('RESUME_REFUSED')
      }else if(![21,22].includes(b.version))refuse('AGENT_SCHEMA_REFUSED')
    }
    ledger??={format:1,binding,sharedId:sharedBefore.id,sharedVersion,stores:before.map(b=>({...b,phase:'pending'}))}
    if(ledger.sharedId!==sharedBefore.id||ledger.sharedVersion!==sharedVersion)refuse('RESUME_REFUSED')
    await backend.withMaintenance({stateRoot,paths:stores.map(s=>s.file)},async owner=>{
      const assertShared=()=>{
        owner.assertOwned()
        const s=inspect(shared,scratch)
        if(s.id!==ledger.sharedId||s.version!==sharedVersion)refuse('SHARED_STATE_CHANGED')
        inventoryOf(stateRoot,options.inventory)
      }
      assertShared()
      for(let i=0;i<total;i++) {
        const item=ledger.stores[i],store=stores[i]
        assertShared()
        const now=inspect(store.file,scratch)
        if(now.id!==item.id||now.owner!==store.id||now.role!=='agent'||!sameCounts(now.counts,item.counts))refuse('INPUT_CHANGED')
        if(now.version===24) {
          if(!previous||!['intent','complete'].includes(item.phase))refuse('RESUME_REFUSED')
          await backend.validateCurrent(store,owner)
          item.phase='complete';save(ledgerFile,ledger);completed++;continue
        }
        if(now.bytes!==item.bytes||now.version!==item.version)refuse('INPUT_CHANGED')
        item.phase='intent';save(ledgerFile,ledger);attempted++
        await backend.migrate(store,owner)
        const after=inspect(store.file,scratch)
        if(after.id!==item.id||after.role!=='agent'||after.owner!==store.id||after.version!==24||!sameCounts(after.counts,item.counts))refuse('POSTCONDITION_FAILED')
        await backend.validateCurrent(store,owner)
        assertShared()
        // Injection is only exposed by the separate synthetic-test backend.
        await backend.afterPublication?.(i)
        item.phase='complete';save(ledgerFile,ledger);completed++
      }
    })
    return {status:'COMPLETE',code:'SCHEMA24_VERIFIED',total,attempted,completed,remaining:total-completed,sharedVersion}
  }catch(error){
    return {status:attempted||completed?'PARTIAL':'REFUSED',code:error instanceof Refusal?error.code:'SDK_OR_IO_REFUSAL',total,attempted,completed,remaining:total-completed}
  }finally{if(scratch){try{fs.rmSync(scratch,{recursive:true,force:true})}catch{return {status:'REFUSED',code:'CLEANUP_UNCONFIRMED',total,attempted,completed,remaining:total-completed}}}}
}
