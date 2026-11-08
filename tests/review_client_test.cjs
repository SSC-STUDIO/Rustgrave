// Exercise the actual page's sync state machine, without opening any browser.
const assert = require('node:assert/strict');
const {test} = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const html = fs.readFileSync(path.join(__dirname, '../review/index.html'), 'utf8');
new vm.Script(html.match(/<script>([\s\S]*?)<\/script>/)[1]);
const source = html.match(/<script>\s*([\s\S]*?)\(function\(\)\{/)[1];
const ReviewMarksSync = vm.runInNewContext(source + '\nReviewMarksSync;');
const copy = value => JSON.parse(JSON.stringify(value));
function memory(initial={}) {
  const values=new Map(Object.entries(initial));
  return {getItem:key=>values.get(key)||null,setItem:(key,value)=>values.set(key,value),removeItem:key=>values.delete(key)};
}
function server(initial) {
  const state={marks:copy(initial),revision:1,posts:[],beforePost:null,fail:false};
  state.request=async (url,options={})=>{
    if(state.fail) throw new Error('offline');
    if(options.method==='POST') {
      const body=JSON.parse(options.body); state.posts.push(body);
      if(state.beforePost) await state.beforePost();
      if(body.baseRevision!==String(state.revision)) return {status:409,ok:false,json:async()=>({ok:false,error:'revision_conflict',revision:String(state.revision),marks:copy(state.marks)})};
      for(const [p,m] of Object.entries(body.changes)){ if(m===null) delete state.marks[p]; else state.marks[p]=m; }
      state.revision++;
      return {status:200,ok:true,json:async()=>({ok:true,revision:String(state.revision),marks:Object.keys(state.marks).length})};
    }
    return {status:200,ok:true,json:async()=>({ok:true,revision:String(state.revision),marks:copy(state.marks)})};
  };
  return state;
}
function client(remote,storage=memory(),preset={}) {
  return new ReviewMarksSync({request:remote.request,storage,key:'review',preset});
}
test('opening uses server marks and never uploads defaults or legacy browser state',async()=>{
  const remote=server({hero:{cat:'direct'},hidden:{cat:'rework'}});
  const store=memory({review:JSON.stringify({hero:{cat:'discard'}})});
  const sync=client(remote,store,{hero:{cat:'discard'},external:{cat:'discard'}});
  await sync.load();
  assert.equal(sync.view().hero.cat,'direct');
  assert.equal(sync.view().hidden.cat,'rework');
  assert.equal(remote.posts.length,0);
  await sync.sync('series');
  assert.equal(remote.posts.length,0);
});
test('only user edits are sent; server entries outside current manifest survive',async()=>{
  const remote=server({hero:{cat:'rework'},historical:{cat:'direct'}});
  const sync=client(remote,memory(),{external:{cat:'discard'}});
  await sync.load(); sync.edit('hero',{cat:'direct'}); await sync.sync('series');
  assert.deepEqual(Object.keys(remote.posts[0].changes),['hero']);
  assert.equal(remote.marks.historical.cat,'direct');
  assert.equal(remote.marks.external,undefined);
});
test('safe pending edits recover without writing on startup, then explicitly sync',async()=>{
  const remote=server({hero:{cat:'rework'},other:{cat:'direct'}}),store=memory();
  let sync=client(remote,store); await sync.load(); sync.edit('hero',{cat:'direct'});
  remote.marks.other={cat:'fx'}; remote.revision++;
  sync=client(remote,store); await sync.load();
  assert.equal(sync.conflicts.length,0); assert.equal(sync.view().hero.cat,'direct');
  assert.equal(remote.posts.length,0);
  await sync.sync('series'); assert.equal(remote.marks.other.cat,'fx');
});
test('overlapping stale edits preserve both versions until explicit resolution',async()=>{
  const remote=server({hero:{cat:'rework'}}),store=memory(),sync=client(remote,store);
  await sync.load(); sync.edit('hero',{cat:'direct'});
  remote.marks.hero={cat:'fx'}; remote.revision++;
  await sync.sync('series');
  assert.equal(remote.marks.hero.cat,'fx'); assert.equal(sync.view().hero.cat,'direct');
  assert.equal(sync.conflicts.length,1);
  const recovered=client(remote,store); await recovered.load();
  assert.equal(recovered.conflicts.length,1); assert.equal(recovered.pending.hero.cat,'direct');
  await recovered.sync('series'); assert.equal(remote.posts.length,1);
  recovered.resolve(); await recovered.sync('series'); assert.equal(remote.marks.hero.cat,'direct');
});
test('disjoint concurrent edits safely rebase without silently retrying',async()=>{
  const remote=server({hero:{cat:'rework'},boss:{cat:'direct'}}),sync=client(remote);
  await sync.load(); sync.edit('hero',{cat:'direct'});
  remote.marks.boss={cat:'fx'}; remote.revision++;
  await sync.sync('series'); assert.equal(remote.posts.length,1); assert.equal(sync.conflicts.length,0);
  await sync.sync('series'); assert.equal(remote.marks.hero.cat,'direct'); assert.equal(remote.marks.boss.cat,'fx');
});
test('edits made while a request is in flight are retained and saved next',async()=>{
  const remote=server({hero:{cat:'rework'}}),sync=client(remote);
  await sync.load(); sync.edit('hero',{cat:'direct',note:'first'});
  let release; const gate=new Promise(resolve=>release=resolve);
  remote.beforePost=()=>gate;
  const saving=sync.sync('series');
  sync.edit('hero',{cat:'direct',note:'second'}); release(); await saving;
  assert.equal(remote.posts.length,2); assert.equal(remote.marks.hero.note,'second');
  assert.equal(Object.keys(sync.pending).length,0);
});
test('disabled localStorage does not block editing, mode-independent sync, or loads',async()=>{
  const denied={getItem(){throw Error('blocked')},setItem(){throw Error('blocked')},removeItem(){throw Error('blocked')}};
  const remote=server({hero:{cat:'rework'}}),sync=client(remote,denied);
  await sync.load(); sync.edit('hero',{cat:'direct'}); await sync.sync('each');
  assert.equal(remote.marks.hero.cat,'direct'); assert.equal(sync.loaded,true);
});
test('network failure keeps unsynced edits, and local reset never deletes server marks',async()=>{
  const remote=server({hero:{cat:'rework'}}),store=memory(),sync=client(remote,store);
  await sync.load(); sync.edit('hero',{cat:'direct'}); remote.fail=true;
  await sync.sync('series'); assert.equal(sync.pending.hero.cat,'direct');
  assert.ok(store.getItem('review:pending'));
  sync.discardPending(); assert.equal(sync.view().hero.cat,'rework');
  assert.equal(remote.marks.hero.cat,'rework');
});
test('editing before the first successful load survives reload and cannot overwrite unknown server values',async()=>{
  const remote=server({hero:{cat:'fx'}}),store=memory(); remote.fail=true;
  let sync=client(remote,store); await sync.load(); sync.edit('hero',{cat:'direct'});
  await sync.sync('series'); assert.equal(remote.posts.length,0);
  remote.fail=false; sync=client(remote,store); await sync.load();
  assert.equal(sync.pending.hero.cat,'direct'); assert.equal(sync.conflicts.length,1);
  assert.equal(remote.marks.hero.cat,'fx');
});
test('reading a server without the new API never falls back to unsafe full uploads',async()=>{
  const requests=[];
  const sync=new ReviewMarksSync({request:async(url,options)=>{requests.push([url,options]);return {ok:false,status:404}},storage:memory(),key:'review'});
  await sync.load(); sync.edit('hero',{cat:'direct'}); await sync.sync('series');
  assert.ok(requests.every(([url])=>url==='/load-marks'));
  assert.equal(sync.pending.hero.cat,'direct');
});
test('equivalent mark field ordering does not create false conflicts',async()=>{
  const remote=server({hero:{cat:'rework',note:'a'}}),store=memory();
  let sync=client(remote,store); await sync.load(); sync.edit('hero',{cat:'direct',note:'a'});
  remote.marks.hero={note:'a',cat:'rework'}; remote.revision++;
  sync=client(remote,store); await sync.load(); assert.equal(sync.conflicts.length,0);
});
test('the complete page opens read-only and edits with localStorage blocked',async()=>{
  class Element {
    constructor(){this.children=[];this.style={};this.value='';this.checked=false;this.classList={toggle(){},add(){},remove(){}};}
    set innerHTML(value){this.children=[];this.html=value;}
    appendChild(child){this.children.push(child);return child;}
    querySelectorAll(){return [];}
    scrollIntoView(){}
  }
  const nodes=new Map(),timers=new Map(); let timerID=0;
  const doc={getElementById(id){if(!nodes.has(id))nodes.set(id,new Element());return nodes.get(id)},
    createElement:()=>new Element(),createDocumentFragment:()=>new Element(),querySelectorAll:()=>[],addEventListener(){}};
  const entry={i:0,p:'assets/hero.png',g:'game',pack:'hero',w:120,h:80,thumb:'thumb.png',qhd:true,uhd:true};
  const remote=server({'assets/hero.png':{cat:'rework',stars:0,note:''},'historical.png':{cat:'direct'}});
  const context={document:doc,window:{REVIEW_DATA:{entries:[entry],families:[{i:0,rep:0,members:[0],label:'hero',group:'game',count:1,w:120,h:80,variants:[entry]}]},REVIEW_PRESET:{}},
    fetch:remote.request,URLSearchParams,location:{search:''},
    setTimeout(fn,ms){const id=++timerID;timers.set(id,{fn,ms});return id;},clearTimeout(id){timers.delete(id);}};
  Object.defineProperty(context,'localStorage',{get(){throw Error('blocked');}});
  vm.runInNewContext(html.match(/<script>([\s\S]*?)<\/script>/)[1],context);
  await new Promise(resolve=>setImmediate(resolve));
  assert.equal(remote.posts.length,0);
  assert.match(nodes.get('syncState').textContent,/已读取项目 2 条/);
  nodes.get('stars').children[2].onclick();
  const scheduled=[...timers.values()].find(item=>item.ms===600);
  assert.ok(scheduled); await scheduled.fn();
  assert.equal(remote.marks['assets/hero.png'].stars,3);
  assert.equal(remote.marks['historical.png'].cat,'direct');
});
