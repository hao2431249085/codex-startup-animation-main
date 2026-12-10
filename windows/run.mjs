import {execFile as rawExec} from 'node:child_process';
import {promisify} from 'node:util';
import {dirname,join,win32} from 'node:path';
import {fileURLToPath} from 'node:url';
import {setTimeout as delay} from 'node:timers/promises';
import {buildInjection} from '../extension/payload.mjs';
import {connect,localSocket,pageTarget} from '../extension/cdp.mjs';

const exec=promisify(rawExec);
const root=dirname(dirname(fileURLToPath(import.meta.url)));

async function verifyListener(port,executable){
  const quote=value=>`'${String(value).replaceAll("'","''")}'`;
  const script=`$ErrorActionPreference='Stop';$port=${port};$expected=${quote(executable)};$rows=@(Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue | ForEach-Object {$proc=Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue;[pscustomobject]@{address=$_.LocalAddress;path=$proc.Path}});if($rows.Count -eq 0){throw 'No listener'};ConvertTo-Json -InputObject $rows -Compress`;
  const {stdout}=await exec('powershell.exe',['-NoLogo','-NoProfile','-NonInteractive','-Command',script],{timeout:8000,maxBuffer:1024*1024});
  const rows=JSON.parse(stdout.trim());
  const listeners=Array.isArray(rows)?rows:[rows];
  if(!listeners.length||listeners.some(row=>row.address!=='127.0.0.1'))throw new Error('The debugging listener is not restricted to 127.0.0.1.');
  const expected=win32.normalize(executable).toLowerCase();
  if(!listeners.some(row=>row.path&&win32.normalize(row.path).toLowerCase()===expected))throw new Error('The debugging port does not belong to the verified Codex executable.');
}

function argumentsFromCli(){
  const values=process.argv.slice(2),read=name=>{const index=values.indexOf(name);return index>=0?values[index+1]:null;};
  const port=Number(read('--port'));
  const bundle=read('--bundle'),executable=read('--executable');
  if(!Number.isInteger(port)||port<1||port>65535||!bundle||!executable)throw new Error('Usage: run.mjs --bundle <package> --port <port> --executable <ChatGPT.exe>');
  if(win32.normalize(executable).toLowerCase()!==win32.normalize(join(bundle,'app','ChatGPT.exe')).toLowerCase())throw new Error('The executable path does not match the installed Codex package.');
  return {port,bundle,executable};
}

async function main(){
  const {port,executable}=argumentsFromCli();
  const source=await buildInjection(root);
  const deadline=Date.now()+45000;
  let lastError='Waiting for the Codex page.';
  let listenerVerified=false;
  while(Date.now()<deadline){
    let client;
    try{
      const response=await fetch(`http://127.0.0.1:${port}/json/list`,{signal:AbortSignal.timeout(1400),redirect:'error'});
      if(!response.ok)throw new Error('The Codex debugging endpoint is not ready.');
      if(!listenerVerified){await verifyListener(port,executable);listenerVerified=true;}
      const targets=await response.json();
      if(!Array.isArray(targets))throw new Error('Codex returned an invalid page list.');
      const target=targets.find(pageTarget);
      if(!target)throw new Error('The Codex main window is not available yet.');
      client=await connect(localSocket(target.webSocketDebuggerUrl,port));
      const result=await client.call('Runtime.evaluate',{expression:source,returnByValue:true,awaitPromise:true},30000);
      if(result.exceptionDetails||result.result?.value?.installed!==true)throw new Error('Could not inject the animation and wallpaper into Codex.');
      if(result.result.value.alreadyActive){
        const status=await client.call('Runtime.evaluate',{expression:'globalThis.__aemeathExtension?.status()',returnByValue:true});
        if(!status.result?.value?.overlay){
          const replay=await client.call('Runtime.evaluate',{expression:'globalThis.__aemeathExtension?.replay?.()',returnByValue:true});
          if(replay.result?.value!==true){
            await client.call('Runtime.evaluate',{expression:'globalThis.__aemeathExtension?.dispose?.()',returnByValue:true});
            const reinstalled=await client.call('Runtime.evaluate',{expression:source,returnByValue:true,awaitPromise:true},30000);
            if(reinstalled.exceptionDetails||reinstalled.result?.value?.installed!==true)throw new Error('Could not restart the animation in the existing Codex window.');
          }
        }
      }
      for(let attempt=0;attempt<100;attempt++){
        const answer=await client.call('Runtime.evaluate',{expression:'globalThis.__aemeathExtension?.status()',returnByValue:true});
        const state=answer.result?.value;
        if(state?.ready&&state?.overlay){console.log(`Animation visible in Codex; wallpaper is prepared behind it; page=${target.url}`);return;}
        if(state?.phase==='failed'||state?.phase==='timeout'||state?.phase==='complete')throw new Error('The animation overlay did not remain visible in the Codex window.');
        await delay(100);
      }
      throw new Error('Timed out while waiting for the Codex animation to initialize.');
    }catch(error){lastError=error.message;}
    finally{client?.close();}
    await delay(350);
  }
  throw new Error(`Windows attachment failed: ${lastError} Codex was not modified and can still be opened normally.`);
}

main().catch(error=>{console.error(error.message);process.exitCode=1;});
