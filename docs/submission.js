// Keep the issue body readable on GitHub and compatible with the review console.
export function submissionDraft(mod,category,description){
  const plain=s=>s.replace(/[@<>\[\]`]/g,' ')
  const title='[MOD] '+plain(mod.name)+' v'+mod.version
  const body=[
    '请把已检查的 ZIP 拖到下一行，等 GitHub 生成附件链接后再提交。请保留下方信息。',
    '', '',
    'MOD ID: '+mod.id,
    '版本: '+mod.version,
    '作者: '+plain(mod.author),
    ...(mod.portedBy?['移植者: '+plain(mod.portedBy)]:[]),
    '分类: '+category,
    '功能: '+plain(description.trim().replace(/\s+/g,' ')),
    '依赖: '+(mod.requires.join(', ')||'无'),
    'SHA-256: '+mod.hash,
    '',
    '我有权在本仓库公开分发这些文件，并同意人工审核和重新打包。'
  ].join('\n')
  return {title,body}
}
