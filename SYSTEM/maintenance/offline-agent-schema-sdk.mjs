// Pinned SOURCE bridge, intentionally no CLI/Doctor/config/plugin bootstrap.
// Runtime loader/artifact and OS confinement remain owning-envelope contracts.
import path from 'node:path'
import fs from 'node:fs'
import { pathToFileURL } from 'node:url'
import { execFileSync } from 'node:child_process'
import { DatabaseSync } from 'node:sqlite'
import { SDK_SOURCE } from './offline-agent-schema.mjs'
export async function loadPinnedSchemaBackend(root) {
  if(execFileSync('git',['-C',root,'rev-parse','HEAD'],{encoding:'utf8'}).trim()!==SDK_SOURCE)throw Error('SOURCE_REFUSED')
  execFileSync('git',['-C',root,'diff','--quiet',SDK_SOURCE,'--','src/state','src/infra','src/commands/doctor-sqlite-maintenance-lock.ts'],{stdio:'ignore'})
  const load=file=>import(pathToFileURL(path.join(root,file)).href)
  const [{withDoctorSqliteMaintenanceLock},{withAgentDatabaseMaintenanceLease},{migrateOpenClawAgentDatabaseForMaintenance,assertOpenClawAgentDatabaseForMaintenance}]=await Promise.all([
    load('src/commands/doctor-sqlite-maintenance-lock.ts'),load('src/state/openclaw-agent-db-maintenance-lease.ts'),load('src/state/openclaw-agent-db-maintenance.ts'),
  ])
  const shape=db=>JSON.stringify(db.prepare("SELECT type,name,tbl_name,sql FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name").all())
  const historical={}
  for(const version of [21,22]){const d=new DatabaseSync(':memory:');try{d.exec(fs.readFileSync(path.join(root,`test/fixtures/sqlite/openclaw-agent-schema-v${version}.sql`),'utf8'));historical[version]=shape(d)}finally{d.close()}}
  return {
    source:SDK_SOURCE,
    validateHistorical:(db,version)=>{if(shape(db)!==historical[version])throw Error('HISTORICAL_SCHEMA_REFUSED')},
    withMaintenance:({stateRoot,paths},run)=>withDoctorSqliteMaintenanceLock({env:{...process.env,OPENCLAW_STATE_DIR:stateRoot},operation:'pinned agent schema migration',protectedPaths:paths,run:lock=>withAgentDatabaseMaintenanceLease({env:process.env,schemaPolicy:'existing',processBound:true},async owner=>run({assertOwned(){lock.assertCurrent();owner.assertOwned()},lease:owner}))}),
    migrate:({id,file},owner)=>{owner.assertOwned();return migrateOpenClawAgentDatabaseForMaintenance({agentId:id,pathname:file},owner.lease)},
    validateCurrent:async({id,file},owner)=>{owner.assertOwned();const db=new DatabaseSync(file,{readOnly:true});try{assertOpenClawAgentDatabaseForMaintenance(db,{agentId:id,pathname:file,allowStartupIndexRepair:false})}finally{db.close()}},
  }
}
