import assert from "node:assert/strict";
import { narrationText, speechChunks, isNarrationVoice } from "../src/lib/narration.ts";
import { narrate, narrationAudio } from "../src/routes/narration.ts";
import { issueToken } from "../src/lib/auth.ts";
const user = "11111111-2222-3333-4444-555555555555";
const reading = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee";
const env = { JWT_SECRET: "narration-test-secret", NARRATION_ENABLED: "true", NARRATIONS: {
  list: async () => ({objects: []}), delete: async () => {}, put: async () => {},
  get: async () => ({body: "audio"})
}};
const token = (await issueToken(env, user)).token;
const request = voice => new Request("https://app/narration", {method:"POST", headers:{Authorization:`Bearer ${token}`}, body:JSON.stringify({readingId:reading, voice})});
const content = {summary:"A calm beginning.", lines:{life:{title:"Life",body:"Steady energy."}}, timeline:{near_future:"A fresh start."},key_insights:["Be curious."]};
let calls = 0;
const speech = async () => { calls++; return new Response("mp3-audio"); };
function database(rows, transaction = [[],[],[],[]]) {
  const queries = [];
  const sql = (parts,...values) => {
    queries.push({text:parts.join("?"), values});
    return { then(resolve,reject) { return Promise.resolve(rows.shift() ?? []).then(resolve,reject); } };
  };
  sql.transaction = async () => transaction;
  return {db:()=>sql,queries};
}
assert.equal(isNarrationVoice("marin"),true);
assert.equal(isNarrationVoice("cedar"),true);
assert.equal(isNarrationVoice("custom"),false);
const spoken = narrationText({...content, ignored:"DO NOT SPEAK THIS", summary:"One \u2014 two."});
assert.ok(spoken.includes("One, two."));assert.ok(spoken.includes("A fresh start."));assert.ok(!spoken.includes("DO NOT SPEAK"));
const long = "A sentence with detail. ".repeat(400);
const chunks = speechChunks(long);
assert.ok(chunks.length > 1 && chunks.every(x=>x.length<=2501));
assert.equal(chunks.join(" "),long.trim());
assert.throws(()=>narrationText({summary:"x".repeat(18001)}));
assert.equal((await narrate(new Request("https://app/narration"),env)).status,401);
assert.equal((await narrate(request("unknown"),env)).status,400);
assert.equal((await narrate(request("marin"),{...env,NARRATION_ENABLED:"false"})).status,503);
let fake=database([[{content}],[{voice:"cedar",part_count:1}]]);
const saved=await narrate(request("marin"),env,fake.db,speech);
assert.deepEqual(await saved.json(),{voice:"cedar",parts:1,cached:true});
assert.equal(fake.queries.length,2,"saved replays need no new subscription or quota reservation");
fake=database([[]]);
assert.equal((await narrate(request("marin"),env,fake.db,speech)).status,404);
fake=database([[{content}],[],[]]);
assert.equal((await narrate(request("marin"),env,fake.db,speech)).status,402);
fake=database([[{content}],[],[{id:user}]], [[],[],[],[]]);
assert.equal((await narrate(request("marin"),env,fake.db,speech)).status,429);
fake=database([[{content}],[],[{id:user}]], [[],[],[],[{id:"job",voice:"cedar",status:"ready",part_count:2}]]);
const replay=await narrate(request("marin"),env,fake.db,speech);
assert.deepEqual(await replay.json(),{voice:"cedar",parts:2,cached:true});
assert.equal(calls,0,"replays, denied requests and quota exhaustion must never call OpenAI");
fake=database([[{content}],[],[{id:user}]], [[],[],[],[{id:"job",voice:"marin",status:"generating",part_count:0}]]);
assert.equal((await narrate(request("marin"),env,fake.db,speech)).status,409);
fake=database([[{content}],[],[{id:user}],[{id:"job"}]], [[],[],[{id:"job"}],[{id:"job",voice:"marin",status:"generating",part_count:0}]]);
assert.equal((await narrate(request("marin"),env,fake.db,speech)).status,200);
assert.equal(calls,1);
fake=database([[{content}],[],[{id:user}],[]], [[],[],[{id:"job"}],[{id:"job",voice:"marin",status:"generating",part_count:0}]]);
assert.equal((await narrate(request("marin"),env,fake.db,async()=>new Response("failure",{status:500}))).status,502);
assert.ok(fake.queries.some(q=>q.text.includes("delete from narration_jobs where id")),"failed synthesis releases its reservation");
fake=database([[]]);
assert.equal((await narrationAudio(new Request(`https://app/narration/audio?readingId=${reading}&part=0`,{headers:{Authorization:`Bearer ${token}`}}),env,fake.db)).status,404);
assert.ok(fake.queries[0].values.includes(user),"audio lookup is scoped to the signed-in owner");
console.log("Narration auth, ownership, entitlement, quota responses, cache reuse, failure cleanup and chunking checks passed");
