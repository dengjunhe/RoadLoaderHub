const fail = (test, msg="ZIP 结构异常，请重新打包。")=>{ if(!test) throw new Error(msg) }
const text = new TextDecoder("utf-8",{fatal:true})
const reserved = /^(con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]) *(\.|$)/i
const idOK = s=>typeof s==="string" && s.length<=64 && /^[a-z0-9][a-z0-9_-]*(\.[a-z0-9_-]+)*$/.test(s) && !reserved.test(s)
const clean = (s,n)=>typeof s==="string" && s.length>0 && s.length<=n && s.trim()===s && !/[\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]/.test(s)
export async function sha(bytes){
  const hash=await crypto.subtle.digest('SHA-256',bytes)
  return Array.from(new Uint8Array(hash),n=>n.toString(16).padStart(2,'0')).join('')
}
async function unpack(raw,method,expected){
  if (!method){fail(raw.length===expected);return raw}
  const reader=new Blob([raw]).stream().pipeThrough(new DecompressionStream('deflate-raw')).getReader()
  const buf=new Uint8Array(expected)
  let pos=0
  try{
    while(true){
      const {done,value}=await reader.read()
      if(done)break
      fail(pos+value.length<=expected,'实际解压体积超过声明，已中止。')
      buf.set(value,pos);pos+=value.length
    }
  }finally{await reader.cancel().catch(()=>{})}
  fail(pos===expected)
  return buf
}
const table=Array.from({length:256},(_,i)=>{
  let c=i
  for(let j=0;j<8;j++) c=c&1 ? (c>>>1)^0xedb88320 : c>>>1
  return c
})
function crc32(bytes){
  let c=0xffffffff
  for(let i=0;i<bytes.length;i++) c=table[(c^bytes[i])&255]^(c>>>8)
  return (c^0xffffffff)>>>0
}
export function validCredits(m){
  if(m.portedBy===undefined)return true
  return clean(m.portedBy,48)
    && (m.originalVersion===undefined||clean(m.originalVersion,32))
    && (m.sourceUrl===undefined||clean(m.sourceUrl,220)&&/^https:\/\/tldworkshop\.com\/mods\/[a-zA-Z0-9_-]+(?:\?target=unity-stable)?$/.test(m.sourceUrl))
}
export async function checkZip(file){
  fail(/\.zip$/i.test(file.name) && file.size>=22 && file.size<=8388608,'请选择不超过 8 MiB 的 MOD ZIP。')
  const bytes=await file.arrayBuffer()
  const d=new DataView(bytes)
  const u16=p=>d.getUint16(p,true),u32=p=>d.getUint32(p,true)
  let end=d.byteLength-22
  while(end>=Math.max(0,d.byteLength-65557) && u32(end)!==0x06054b50)end--
  fail(end>=0 && u32(end)===0x06054b50 && !u32(end+4) && u32(0)===0x04034b50,'无法识别 ZIP，请使用普通 ZIP 格式。')
  const count=u16(end+10),start=u32(end+16)
  fail(count>0 && count<=512 && u16(end+8)===count,'压缩包限 1 到 512 项，不支持分卷。')
  fail(start+u32(end+12)===end && end+22+u16(end+20)===bytes.byteLength)
  let p=start,total=0
  const names=new Set(),files=new Map()
  for(let i=0;i<count;i++){
    fail(u32(p)===0x02014b50)
    const flags=u16(p+8),method=u16(p+10),size=u32(p+24),len=u32(p+20),attr=(u32(p+38)>>>16)&0xf000
    const n=u16(p+28),offset=u32(p+42),name=text.decode(new Uint8Array(bytes,p+46,n))
    fail(!(flags&1) && [0,8].includes(method),'不支持加密或特殊压缩方式。')
    fail([0,0x4000,0x8000].includes(attr),'不支持符号链接或特殊文件。')
    const key=name.replace(/\/$/,'')
    fail(key.length<=160 && !/[\\:*?"<>|]/.test(key) && key.split('/').every(s=>clean(s,100) && !s.startsWith('.') && !s.endsWith('.') && !reserved.test(s)),'存在不安全路径、保留名称或隐藏文件。')
    fail(!names.has(key.toLowerCase()),'文件路径重复，请检查大小写。')
    names.add(key.toLowerCase())
    const crc=u32(p+16)
    p+=46+n+u16(p+30)+u16(p+32)
    fail(p<=end && u32(offset)===0x04034b50 && u16(offset+8)===method && !(u16(offset+6)&1))
    const localN=u16(offset+26)
    fail(text.decode(new Uint8Array(bytes,offset+30,localN))===name)
    const from=offset+30+localN+u16(offset+28)
    fail(from+len<=start)
    if(name.endsWith('/')){fail(size===0);continue}
    fail(/\.(gd|json|md|txt|png|jpg|jpeg|webp|ogg|wav|csv|tres|tscn|gdshader|svg)$/i.test(name),'不支持的文件类型：'+name)
    total+=size
    fail(total<=33554432,'解压后不能超过 32 MiB。')
    if(name.endsWith('mod.json'))fail(size<=65536,'mod.json 超过 64 KiB。')
    const content=await unpack(new Uint8Array(bytes,from,len),method,size)
    fail(crc32(content)===crc,'文件校验失败，请重新打包。')
    fail(!(content[0]===77 && content[1]===90),'不可包含可执行程序。')
    if(/\.(gd|json|md|txt|csv|tres|tscn|gdshader|svg)$/i.test(name)){
      fail(!content.includes(0),'发现异常文本。')
      text.decode(content)
    }
    files.set(name,content)
  }
  fail(p===end)
  const manifests=[...files.keys()].filter(n=>/(^|\/)mod\.json$/i.test(n))
  fail(manifests.length===1,'请放入一个 mod.json，每个 ZIP 只能有一个 MOD。')
  const root=manifests[0].slice(0,-8)
  fail(root.split('/').length<=2 && files.has(root+'mod.json') && [...files.keys()].every(n=>n.startsWith(root)),'mod.json 和 main.gd 应在根目录或唯一一层子目录内。')
  fail(text.decode(files.get(root+'main.gd')||new Uint8Array()).trim(),'缺少 main.gd 入口脚本，或文件为空。')
  let m
  try{m=JSON.parse(text.decode(files.get(root+'mod.json')))}catch{throw Error('mod.json 不是有效的 JSON。')}
  fail(m && idOK(m.id),'请使用小写字母或数字开头的 MOD ID，最多 64 位。')
  fail(clean(m.name,60) && clean(m.author,48),'请在 mod.json 中填写名称 name 和作者 author。')
  fail(clean(m.version,24) && /^(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})\.(0|[1-9]\d{0,5})$/.test(m.version),'版本号需要三段数字，例如 1.0.0。')
  fail(m.apiVersion===undefined||m.apiVersion===1,'不支持此插件接口版本，请将 apiVersion 设为数字 1。')
  fail(validCredits(m),'请核对移植者、原作版本或 TLD Workshop 原作链接。')
  const deps=m.requires===undefined?[]:m.requires
  fail(Array.isArray(deps) && deps.length<=32 && deps.every(idOK) && new Set(deps).size===deps.length && !deps.includes(m.id),'依赖无效、重复或包含自己。')
  return {id:m.id,name:m.name,author:m.author,version:m.version,requires:deps,...(m.apiVersion===1?{apiVersion:1}:{}),
    ...(m.portedBy?{portedBy:m.portedBy,sourceUrl:m.sourceUrl,originalVersion:m.originalVersion}:{}),hash:await sha(bytes)}
}
