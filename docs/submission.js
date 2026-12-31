// GitHub caps normal issue attachments at 25 MB. Large files use a public release.
export const ISSUE_LIMIT=25_000_000
export function releaseZip(url){
  if(typeof url!=='string'||url.length>1500)return false
  const m=/^https:\/\/github\.com\/([A-Za-z0-9][A-Za-z0-9-]{0,38})\/([A-Za-z0-9_.-]{1,100})\/releases\/download\/([^/\\?#\s<>()\[\]"]+)\/([^/\\?#\s<>()\[\]"]+)$/.exec(url)
  if(!m||['.','..'].includes(m[2])||url!==m[0])return false
  try{
    const segments=m.slice(3).map(s=>decodeURIComponent(s))
    return segments.every(s=>s.length<=255 && s.trim()===s && s!=='.' && s!=='..' &&
      !/[\\/:?#%\x00-\x1f\x7f-\x9f\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]/.test(s))
      && /\.zip$/i.test(segments[1])
  }catch{return false}
}
export function submissionDraft(mod,category,description,release=''){
  if(release&&!releaseZip(release))throw Error('请填写公开的 GitHub Release ZIP 下载链接。')
  const plain=s=>s.replace(/[@<>\[\]`]/g,' ')
  const title='[MOD] '+plain(mod.name)+' v'+mod.version
  const body=[
    ...(release?['已在 GitHub Release 公开提供此 ZIP。请保留下方信息。','',release,'']:
      ['请把已检查的 ZIP 拖到下一行，等 GitHub 生成附件链接后再提交。请保留下方信息。','','']),
    'MOD ID: '+mod.id,
    '版本: '+mod.version,
    '作者: '+plain(mod.author),
    ...(mod.portedBy?['移植者: '+plain(mod.portedBy)]:[]),
    '分类: '+category,
    '功能: '+plain(description.trim().replace(/\s+/g,' ')),
    '依赖: '+(mod.requires.join(', ')||'无'),
    'SHA-256: '+mod.hash,
    '',
    '本 MOD 按 MITNC-1.0（No Claude）授权，ZIP 内已附完整许可文件。',
    '我有权在本仓库公开分发这些文件，并同意人工审核和重新打包。'
  ].join('\n')
  return {title,body}
}
