// Pure synthetic contract tests; no runtime/API/filesystem mutation beyond reading schema.
const assert=require('node:assert/strict'),path=require('node:path')
const Ajv=require(path.join(process.env.QUALIFICATION_NODE_MODULES,'ajv/dist/2020.js'))
const schema=require('../schemas/workspace-reconnect-proposal.schema.json')
const check=new Ajv({allErrors:true,strict:true}).compile(schema)
const ref='ref_'+'a'.repeat(32),unknown={state:'unresolved'}
function fixture(){return {format:'clawmax.workspace-reconnect/v1-proposal',sensitivity:'private-operation-only',workspace:{sourceRef:ref,destinationRef:ref,artifactRef:ref},registrationPolicy:'create_only_no_overwrite',idPolicy:'preserve_or_refuse',agents:[{id:'synthetic-reader',runtime:unknown,models:{primary:unknown,backup:unknown,selection:unknown,preference:unknown},skills:unknown,toolPolicy:unknown,credentialRequirements:[{requirementRef:ref,purpose:'model_provider',resolution:{state:'owner_reconnect'}}]}]}}
function valid(v){return check(v)&&new Set(v.agents.map(a=>a.id)).size===v.agents.length}
assert(valid(fixture()))
const known=fixture();Object.assign(known.agents[0],{runtime:{state:'known',value:'openclaw'},skills:{state:'known',value:[]}});known.agents[0].models.backup={state:'none'};assert(valid(known))
let negative=0
for(const edit of [v=>v.agents[0].models.primary={state:'known',value:{catalogRef:ref,modelId:'https://synthetic.invalid/model'}},v=>v.agents[0].skills={state:'known',value:['a/../../secret']},v=>v.token='SYNTHETIC_SECRET',v=>v.agents[0].password='SYNTHETIC_SECRET',v=>v.workspace.path='/synthetic/home',v=>v.agents[0].runtime={state:'known'},v=>v.agents[0].skills={state:'unresolved',value:[]},v=>v.agents[0].targetId='different',v=>v.registrationPolicy='upsert',v=>v.agents.push({...v.agents[0]}),v=>v.agents[0].credentialRequirements[0].resolution={state:'target_verified'},v=>v.agents[0].toolPolicy={state:'reference_only',policyRef:ref,allow:['*']},v=>v.agents[0].models.primary={state:'known',value:{catalogRef:ref,modelId:'https://synthetic.invalid/?key=secret'}}]){const v=fixture();edit(v);assert(!valid(v));negative++}
console.log(JSON.stringify({syntheticPositiveCases:2,syntheticNegativeCases:negative,sourceOnly:true,executionAdmission:false}))
