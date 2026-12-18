// Offline interaction test of the actual uihtml script with a minimal DOM.
const fs = require('fs'), path = require('path'), assert = require('assert');
const html = fs.readFileSync(path.join(__dirname,'..','runCaseTree.html'),'utf8');
class Element {
    constructor(tag){this.tag=tag; this.children=[]; this.value=''; this.dataset={}; this.style={}; this.offsetWidth=175; this.offsetHeight=96; this.scrollTop=0}
    appendChild(child){child.parent=this;this.children.push(child)}
    set textContent(s){this.children=[];this.text=s}
    setAttribute(k,v){this[k]=v}
    addEventListener(){}
    focus(){}
    querySelector(k){return this.children[0]}
    querySelectorAll(cls){return this.all().filter(e=>'.'+e.className===cls)}
    closest(selector){assert.equal(selector,'[hidden]');return this.hidden?this:this.parent?.closest(selector)}
    all(){return [this,...this.children.flatMap(child=>child.all())]}
}
const main = new Element('main'), input = new Element('input'), menu = new Element('div');
for(const [,action] of html.matchAll(/data-action="(\w+)"/g)){
    const b=new Element('button');b.dataset.action=action;menu.appendChild(b);
}
const visible=()=>menu.children.filter(b=>!b.hidden).map(b=>b.dataset.action);
const actions=['view','report','run','update','runSheet','updateSheet','updateBook','open'];
const document = {querySelector:k=>({main,input})[k],getElementById:()=>menu,
    createElement:tag=>new Element(tag),addEventListener(){}};
const window = new Element();
const setup = new Function('window','document','innerWidth','innerHeight',
    html.split('<script>')[1].split('</script>')[0]+';return setup')(window,document,322,369);
const rows=['PowerON','Ready','Fault'].map((name,i)=>({name,index:i+1,file:'C:\\tests\\HV.xlsx',
    sheet:i<2?'Coord':'Faults',status:i<2?'pass':'fail',checked:true}));
const data = {rows,project:'a',busy:false,canRun:true,revision:5};
const bridge = {Data:JSON.stringify(data),addEventListener:(k,fn)=>bridge.receive=fn};
setup(bridge);
const find = cls=>main.all().filter(e=>e.className===cls);
assert.equal(find('book').length,1);
assert.equal(find('folder').length,2);
assert.deepEqual(find('badge').map(e=>e.text),['PASS','PASS','FAIL']);
find('branch')[0].onclick();
assert(find('group')[0].hidden);
input.value='fAu'; input.oninput();
assert.equal(find('badge').length,1);
assert(!find('group')[0].hidden);
const checkbox=find('caseCheck')[0];
checkbox.checked=false;checkbox.onchange();
assert.deepEqual(JSON.parse(bridge.Data).checked,[1,2]);
const rightClick={preventDefault(){},clientX:1,clientY:1};
find('branch')[0].oncontextmenu(rightClick);
assert.deepEqual(visible(),['updateBook']);
find('branch')[1].oncontextmenu(rightClick);
assert.deepEqual(visible(),['runSheet','updateSheet','updateBook']);
const beforePick=bridge.Data;
find('caption').find(el=>el.text==='Fault').onclick();
assert.equal(bridge.Data,beforePick);
find('leaf fail')[0].oncontextmenu(rightClick);
menu.onclick({target:{dataset:{action:'view'}}});
assert.equal(JSON.parse(bridge.Data).action,'view');
assert.deepEqual(JSON.parse(bridge.Data).checked,[1,2]);
for(const action of actions){
    find('leaf fail')[0].oncontextmenu({preventDefault(){},clientX:5,clientY:10});
    assert(!menu.hidden);assert.deepEqual(visible(),actions);
    menu.onclick({target:{dataset:{action}}});
    const message=JSON.parse(bridge.Data);
    assert.equal(message.name,'Fault');assert.equal(message.action,action);
    assert.deepEqual(message.checked,[1,2]);assert.equal(message.revision,5);
}
input.value='';input.oninput();
assert(find('group')[0].hidden);
find('leaf pass')[0].oncontextmenu(rightClick);
menu.onclick({target:{dataset:{action:'report'}}});
assert.equal(JSON.parse(bridge.Data).name,'PowerON');
assert.equal(find('leaf fail')[0].dataset.active,'true');
assert.equal(find('leaf pass')[0].dataset.active,'false');
assert(!find('caseCheck')[2].checked);
bridge.Data=JSON.stringify({...data,rows:rows.slice(0,1),busy:true,project:'b'});
bridge.receive();
assert.equal(find('badge').length,1);
for(const cls of ['caseCheck','bookCheck','folderCheck'])assert(find(cls)[0].disabled);
const second={...rows[0],name:'Other',index:4,file:'other.xlsx',checked:false};
bridge.Data=JSON.stringify({...data,rows:[...rows,second],project:'two files',canRun:false});
bridge.receive();
assert.equal(find('folder').length,3);
find('branch').at(-1).oncontextmenu(rightClick);
assert(menu.children.find(btn=>btn.dataset.action==='runSheet').disabled);
menu.onclick({target:{dataset:{action:'updateSheet'}}});
assert.equal(JSON.parse(bridge.Data).name,'Other');
function toggle(box,checked,expected){
    box.checked=checked;box.onchange();
    const event=JSON.parse(bridge.Data);
    assert.equal(event.action,'select');assert.deepEqual(event.checked,expected);
}
assert(find('bookCheck')[0].checked);
assert(!find('bookCheck')[1].checked);
toggle(find('caseCheck')[0],false,[2,3]);
assert(find('folderCheck')[0].indeterminate && find('bookCheck')[0].indeterminate);
toggle(find('folderCheck')[0],true,[1,2,3]);
assert(find('bookCheck')[0].checked && !find('bookCheck')[0].indeterminate);
toggle(find('bookCheck')[1],true,[1,2,3,4]);
find('branch')[0].onclick();
toggle(find('bookCheck')[0],false,[4]);
assert(find('group')[0].hidden && find('folderCheck')[2].checked);
input.value='Ready';input.oninput();
toggle(find('folderCheck')[0],true,[1,2,4]);
assert(find('bookCheck')[0].indeterminate);
toggle(find('bookCheck')[0],true,[1,2,3,4]);
assert(find('caseCheck')[0].checked);
input.value='';input.oninput();
assert(find('caseCheck').every(box=>box.checked));
toggle(find('bookCheck')[0],false,[4]);
toggle(find('bookCheck')[1],false,[]);
// Shift+name selects visible rows, without ticking or running anything yet.
find("branch")[0].onclick(); // reopen the workbook collapsed above
const pick=(i,shiftKey=false)=>find('caseCheck')[i].parent.children[1].onclick({shiftKey});
pick(2);const before=bridge.Data;pick(0,true);
assert.equal(bridge.Data,before);
assert.equal(main.all().filter(el=>el.dataset.range==='true').length,3);
toggle(find('caseCheck')[1],true,[1,2,3]);
assert(find('bookCheck')[0].checked);
pick(0);pick(2,true);toggle(find('caseCheck')[2],false,[]);
find('branch')[1].onclick(); // hide Coord
pick(2);pick(3,true);toggle(find('caseCheck')[2],true,[3,4]);
find('branch')[1].onclick();
input.value='a';input.oninput(); // Ready and Fault
pick(0);pick(1,true);toggle(find('caseCheck')[0],true,[2,3,4]);
assert(find('bookCheck')[0].indeterminate);
input.value='';input.oninput();
toggle(find('caseCheck')[0],true,[1,2,3,4]);
find('caseCheck')[2].onclick({shiftKey:true});
toggle(find('caseCheck')[2],false,[4]);
console.log('PASS: tree, filters, checked rows, verdicts, scoped actions and busy state');
