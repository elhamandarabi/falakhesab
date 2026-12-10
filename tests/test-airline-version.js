// Airline picker shows only airlines and starts empty; version shown in the menu (demo data)
const { chromium } = require('playwright');
const ok=(c,m)=>{console.log((c?'PASS ':'FAIL ')+m);if(!c)process.exitCode=1};
(async()=>{
 const b=await chromium.launch();const p=await b.newPage({viewport:{width:1300,height:950}});const errs=[];p.on('pageerror',e=>errs.push(e.message));
 await p.route(/fonts\.g/,r=>r.abort());
 await p.goto('file://'+process.cwd()+'/site/_demo.html#/ticket/new');await p.waitForTimeout(1200);
 const hash=async(h,ms=800)=>{await p.evaluate(x=>location.hash=x,h);await p.waitForTimeout(ms)};
 const opts=await p.locator('#fAir option').allInnerTexts();
 ok(await p.inputValue('#fAir')==='','new ticket: no airline preselected');
 ok(/Select airline/.test(opts[0]),'first choice is "Select airline…"');
 ok(opts.length===3&&opts.every(o=>!/Office|Supplies|Landlord|Rent/i.test(o)),'only the 2 airlines listed, no office suppliers: '+opts.join(' | '));
 await p.fill('#fPax','Test Pax');await p.selectOption('#fCust',{index:1});await p.fill('#fSell','100');await p.fill('#fCost','90');await p.click('#saveBtn');await p.waitForTimeout(700);
 ok(/Choose the airline/.test(await p.locator('body').innerText())&&/ticket\/new/.test(p.url()),'saving without airline is refused');
 // an old ticket whose airline is a normal supplier keeps showing it
 await p.evaluate(()=>{const d=JSON.parse(localStorage.getItem('falak_io_demo_v2'));const sup=d.records.find(r=>r.type==='supplier'&&r.data.kind!=='airline');const t=d.records.find(r=>r.type==='ticket');t.data.airline=sup.id;localStorage.setItem('falak_io_demo_v2',JSON.stringify(d));window.__sup=sup.data.name});
 await p.reload();await p.waitForTimeout(1000);
 const tid=await p.evaluate(()=>JSON.parse(localStorage.getItem('falak_io_demo_v2')).records.find(r=>r.type==='ticket').id);
 await hash('#/ticket/edit/'+tid);const sel=await p.locator('#fAir option:checked').innerText();
 ok(sel&&!/Select airline/.test(sel),'old ticket keeps its (non-airline) supplier: '+sel);
 // no supplier marked as airline → all suppliers listed with a hint
 await p.evaluate(()=>{const d=JSON.parse(localStorage.getItem('falak_io_demo_v2'));d.records.forEach(r=>{if(r.type==='supplier')r.data.kind=''});localStorage.setItem('falak_io_demo_v2',JSON.stringify(d))});
 await p.reload();await p.waitForTimeout(1000);await hash('#/ticket/new');
 ok(/No supplier is marked as Airline yet/.test(await p.locator('#view').innerText())&&(await p.locator('#fAir option').count())>3,'no airlines marked: all suppliers + hint');
 await p.click('#tkNewAir');await p.waitForTimeout(700);ok(/#\/supplier\/new/.test(p.url())&&await p.inputValue('#fKind')==='airline','"+ Add airline" opens a new supplier marked Airline');
 const v=await p.locator('#sideFoot .ver').innerText();ok(/^v20\d\d\.\d\d\.\d\d-\d{4}$/.test(v),'version shown in the menu: '+v);
 ok(!errs.length,'no page errors '+errs.join(' | '));await b.close()})();
