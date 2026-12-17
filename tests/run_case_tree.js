// Offline interaction test of the actual uihtml script with a minimal DOM.
const fs = require('fs'), path = require('path'), assert = require('assert');
const html = fs.readFileSync(path.join(__dirname,'..','runCaseTree.html'),'utf8');
class Element {
    constructor(tag){this.tag=tag; this.children=[]; this.value=''; this.dataset={}; this.style={}; this.offsetWidth=175; this.offsetHeight=96; this.scrollTop=0}
    appendChild(child){this.children.push(child)}
    set textContent(s){this.children=[];this.text=s}
    setAttribute(k,v){this[k]=v}
    addEventListener(){}
    focus(){}
    querySelector(k){return this.children[0]}
    all(){return [this,...this.children.flatMap(child=>child.all())]}
}
const main = new Element('main'), input = new Element('input'), menu = new Element('div');
menu.appendChild(new Element('button'));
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
const checkbox=main.all().find(e=>e.type==='checkbox');
checkbox.checked=false;checkbox.onchange();
assert.deepEqual(JSON.parse(bridge.Data).checked,[1,2]);
for(const action of ['run','update','open']){
    find('leaf fail')[0].oncontextmenu({preventDefault(){},clientX:5,clientY:10});
    assert(!menu.hidden);
    menu.onclick({target:{dataset:{action}}});
    const message=JSON.parse(bridge.Data);
    assert.equal(message.name,'Fault');assert.equal(message.action,action);
    assert.deepEqual(message.checked,[1,2]);assert.equal(message.revision,5);
}
input.value='';input.oninput();
assert(find('group')[0].hidden);
assert(!main.all().filter(e=>e.type==='checkbox')[2].checked);
bridge.Data=JSON.stringify({...data,rows:rows.slice(0,1),busy:true,project:'b'});
bridge.receive();
assert.equal(find('badge').length,1);
assert(main.all().find(e=>e.type==='checkbox').disabled);
console.log('PASS: tree, filters, checked rows, verdicts, scoped actions and busy state');
