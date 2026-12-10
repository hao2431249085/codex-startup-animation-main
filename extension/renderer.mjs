// Runtime-only appearance layer. No writes to the installed application.
export function installRenderer(payload, mount) {
  if(window.top!==window)return {installed:false,reason:'child-frame'};
  if(window.__aemeathExtension)return {installed:true,alreadyActive:true};
  let frame=null,watchdog=0,observer=null,priorFocus=null,disposed=false;
  let ready=false,completed=false,phase='loading',wallpaperURL=null,lastImage=null,backgroundGeneration=0;
  const root=document.documentElement;
  const before=new Map(['--aemeath-wallpaper','--aemeath-wash'].map(key=>[key,[root.style.getPropertyValue(key),root.style.getPropertyPriority(key)]]));
  const originalAttribute=root.getAttribute('data-aemeath-skin');
  const style=document.createElement('style');style.id='aemeath-extension-style';style.textContent=payload.skin;
  (document.head||document.documentElement).appendChild(style);
  const settingsButton=document.createElement('button');
  settingsButton.id='aemeath-wallpaper-settings';settingsButton.type='button';settingsButton.textContent='⚙';
  settingsButton.title='启动动画与背景设置（Ctrl+Alt+B）';settingsButton.setAttribute('aria-label',settingsButton.title);settingsButton.hidden=true;
  settingsButton.addEventListener('click',()=>show(true));
  function attachSettingsButton(){if(document.body&&!settingsButton.isConnected)document.body.appendChild(settingsButton);}
  attachSettingsButton();
  function removeOverlay(){
    clearTimeout(watchdog);observer?.disconnect();observer=null;
    frame?.remove();frame=null;
    if(priorFocus?.isConnected)priorFocus.focus();priorFocus=null;
  }
  function dispose(){
    if(disposed)return;disposed=true;removeOverlay();style.remove();
    settingsButton.remove();
    backgroundGeneration++;
    if(wallpaperURL)URL.revokeObjectURL(wallpaperURL);wallpaperURL=null;lastImage=null;
    originalAttribute===null?root.removeAttribute('data-aemeath-skin'):root.setAttribute('data-aemeath-skin',originalAttribute);
    for(const [key,[value,priority]] of before)value?root.style.setProperty(key,value,priority):root.style.removeProperty(key);
    window.removeEventListener('message',message);window.removeEventListener('keydown',keyboard,true);
    delete window.__aemeathExtension;
  }
  async function background(data){
    if(typeof data.image!=='string'||!/^data:image\/(png|jpeg|webp);base64,/.test(data.image))return;
    const strength=Number.isFinite(data.strength)?Math.max(0,Math.min(75,data.strength)):42;
    const generation=++backgroundGeneration;
    const setStrength=()=>{root.style.setProperty('--aemeath-wash',String(Math.max(.15,.4-strength/300)));root.toggleAttribute('data-aemeath-skin',strength>0);};
    if(strength===0){
      root.style.removeProperty('--aemeath-wallpaper');setStrength();
      if(wallpaperURL)URL.revokeObjectURL(wallpaperURL);wallpaperURL=null;lastImage=null;
      return;
    }
    if(data.image===lastImage&&wallpaperURL){setStrength();return;}

    let nextURL=null;
    try{
      const comma=data.image.indexOf(','),mime=data.image.slice(5,data.image.indexOf(';')),encoded=data.image.slice(comma+1),chunks=[];
      const chunkSize=256*1024;
      for(let offset=0;offset<encoded.length;offset+=chunkSize){
        if(disposed||generation!==backgroundGeneration)return;
        const binary=atob(encoded.slice(offset,offset+chunkSize)),bytes=new Uint8Array(binary.length);
        for(let i=0;i<binary.length;i++)bytes[i]=binary.charCodeAt(i);
        chunks.push(bytes);
        if(offset+chunkSize<encoded.length)await new Promise(resolve=>setTimeout(resolve,0));
      }
      nextURL=URL.createObjectURL(new Blob(chunks,{type:mime}));
      const image=document.createElement('img');image.src=nextURL;await image.decode();
      if(disposed||generation!==backgroundGeneration){URL.revokeObjectURL(nextURL);return;}
      const previous=wallpaperURL;wallpaperURL=nextURL;nextURL=null;lastImage=data.image;
      root.style.setProperty('--aemeath-wallpaper',`url(${JSON.stringify(wallpaperURL)})`);setStrength();
      if(previous)setTimeout(()=>URL.revokeObjectURL(previous),1000);
    }catch(error){
      if(nextURL)URL.revokeObjectURL(nextURL);
      console.error('Codex wallpaper preparation failed:',error.message);
    }
  }
  function show(settings=false){
    if(disposed||frame)return;
    priorFocus=document.activeElement;phase=settings?'settings':'loading';
    frame=document.createElement('iframe');frame.id='aemeath-extension-overlay';frame.title='启动动画';
    for(const [name,value] of Object.entries({position:'fixed',inset:'0',width:'100vw',height:'100vh',boxSizing:'border-box',display:'block',visibility:'visible',opacity:'1',pointerEvents:'auto',margin:'0',padding:'0',border:'0',outline:'0',boxShadow:'none',zIndex:'2147483647',background:'#08060d',colorScheme:'dark'}))frame.style.setProperty(name.replace(/[A-Z]/g,letter=>`-${letter.toLowerCase()}`),value,'important');
    const current=frame;
    current.addEventListener('load',()=>{
      if(frame!==current||disposed)return;
      try{
        const win=current.contentWindow,doc=win.document;
        // No inline script, eval, network server, or CSP change is needed.
        doc.body.innerHTML=payload.html;
        const css=doc.createElement('style');css.textContent=payload.css;doc.head.appendChild(css);
        win.AEMEATH_EXTERNAL=true;win.AEMEATH_ASSETS=payload.assets;win.AEMEATH_OPEN_SETTINGS=settings;
        // The function is compiled in the parent realm. A closure-bound bridge
        // preserves frame identity without weakening postMessage source checks.
        win.AEMEATH_SEND=data=>message({source:win,data});
        mount(win);current.focus();
      }catch(error){phase='failed';console.error('Aemeath extension:',error.message);removeOverlay();}
    },{once:true});
    current.src='about:blank';document.body.appendChild(current);
    watchdog=setTimeout(()=>{phase='timeout';removeOverlay();},25000);
  }
  function message(event){
    if(!frame||event.source!==frame.contentWindow||event.data?.type!=='aemeath-boot')return;
    const data=event.data;
    if(data.action==='background')background(data);
    if(data.action==='ready'){ready=true;phase='playing';}
    if(data.action==='complete'){completed=true;phase='complete';removeOverlay();settingsButton.hidden=false;}
    if(data.action==='assetError'){phase='failed';removeOverlay();settingsButton.hidden=false;}
    if(data.action==='settings-open'){phase='settings';clearTimeout(watchdog);}
    if(data.action==='settings-close'){phase='playing';watchdog=setTimeout(removeOverlay,25000);}
    if(data.action==='restore')dispose();
  }
  function keyboard(event){
    if(event.ctrlKey&&event.altKey&&event.code==='KeyB'){event.preventDefault();event.stopPropagation();show(true);}
  }
  window.addEventListener('message',message);window.addEventListener('keydown',keyboard,true);
  window.__aemeathExtension={dispose,openSettings:()=>show(true),replay:()=>{if(disposed||frame)return false;ready=false;completed=false;phase='loading';show();return true;},status:()=>({ready,completed,phase,overlay:!!frame&&frame.isConnected,wallpaper:root.hasAttribute('data-aemeath-skin'),imageBytes:root.style.getPropertyValue('--aemeath-wallpaper').length})};
  if(document.body)show();
  else{observer=new MutationObserver(()=>{if(document.body){observer.disconnect();observer=null;attachSettingsButton();show();}});observer.observe(document,{childList:true,subtree:true});}
  return {installed:true};
}
