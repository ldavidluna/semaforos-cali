// Conecta el geovisor con Supabase: lee la vista `estado` y escribe con la función `reportar`.
{
const {url,key}=window.GEOVISOR||{};
const api=async(ruta,cuerpo)=>{
  const r=await fetch(url.replace(/\/+$/,'')+'/rest/v1/'+ruta,{method:cuerpo?'POST':'GET',headers:{apikey:key,...(cuerpo&&{'content-type':'application/json'})},body:cuerpo&&JSON.stringify(cuerpo),cache:'no-store',signal:AbortSignal.timeout(15000)});
  if(r.ok)return r.status===204?null:r.json().catch(()=>null);
  const e=await r.json().catch(()=>({}));throw Object.assign(Error(e.message||r.status),{code:e.message==='LIMITE'?'limite':'unavailable'});
};
let avisar=()=>{};
const leer=async()=>{const filas=await api('estado?select=id,v,p,t,h');avisar({docs:filas.map(f=>({id:String(f.id),data:()=>f})),metadata:{fromCache:false}})};
const db={
  doc:ruta=>({set:async d=>{const h=d.h[0];await api('rpc/reportar',{interseccion:+ruta.split('/')[1],vehicular:h.v??null,peatonal:h.p??null,nota:h.n??null});leer().catch(()=>{})}}),
  collection:()=>({limit:()=>({onSnapshot:(ok)=>{avisar=ok;leer().catch(e=>console.error(e));setInterval(()=>document.hidden||leer().catch(()=>{}),60000)}})})
};
const downloads={save:async({filename,data})=>{const a=document.createElement('a');a.href=URL.createObjectURL(data);a.download=filename;a.click();setTimeout(()=>URL.revokeObjectURL(a.href),1000)}};
window.geovisorBase={use:async n=>n==='db'?(url&&key?db:null):n==='downloads'?downloads:n==='user'?{can:async()=>true}:null};
}
