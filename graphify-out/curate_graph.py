"""Rebuild the curated file-level view from the preserved full graph."""
import json
import posixpath
import re
import os
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'graphify-out'
BASE = OUT / 'backups/before-curation/graph.json'
raw = json.loads(BASE.read_text())
docs = {'README.md', 'final_requirements_vbatponsel.md'}
decorative = {
    'skeleton_loading.dart', 'shimmer_effect.dart', 'pulsing_signal_dot.dart',
    'profile_bubble_chat.dart', 'sliding_banner_card.dart',
}
sources = sorted({n.get('source_file') for n in raw['nodes']
                  if (n.get('source_file') or '').startswith('lib/')
                  and Path(n['source_file']).suffix == '.dart'
                  and Path(n['source_file']).name not in decorative})

def file_id(source):
    return 'file_' + re.sub(r'\W+', '_', source.lower())

nodes, mapping = {}, {}
for source in sources + ['pubspec.yaml']:
    nid = file_id(source)
    members = [n for n in raw['nodes'] if n.get('source_file') == source]
    nodes[nid] = dict(id=nid, label=Path(source).name, file_type='code',
                      source_file=source, source_location=None, _origin='ast',
                      granularity='file',
                      symbols=sorted({n['label'] for n in members
                                      if n.get('source_location')}))
    for n in members:
        mapping[n['id']] = nid

for n in raw['nodes']:
    if n.get('source_file') in docs:
        copy = {k: v for k, v in n.items() if k not in ('community', 'community_name')}
        nodes[n['id']] = copy
        mapping[n['id']] = n['id']

edges = {}
def add_edge(source, target, relation, evidence):
    if source == target or source not in nodes or target not in nodes:
        return
    key = (source, target, relation)
    if key not in edges:
        edges[key] = dict(source=source, target=target, relation=relation,
                          confidence=evidence.get('confidence', 'EXTRACTED'),
                          confidence_score=evidence.get('confidence_score', 1.0),
                          source_file=evidence.get('source_file'),
                          source_location=evidence.get('source_location'),
                          weight=1.0, evidence=[])
    edges[key]['evidence'].append(evidence)

# Local Dart imports are resolved from their literal URI, avoiding name collisions
# in the original symbol graph's shared import nodes.
unresolved = []
for source in sources:
    text = (ROOT / source).read_text()
    for match in re.finditer(r"\b(import|export|part)\s+['\"]([^'\"]+)['\"]", text):
        uri = match.group(2)
        if uri.startswith('package:vbat_ponsel/'):
            target = 'lib/' + uri.split('/', 1)[1]
        elif uri.startswith(('dart:', 'package:')):
            continue
        else:
            target = posixpath.normpath(posixpath.join(posixpath.dirname(source), uri))
        if target not in sources:
            if not (ROOT / target).exists():
                unresolved.append(dict(source_file=source, target=target))
            continue
        add_edge(file_id(source), file_id(target), 'imports' if match.group(1) == 'import' else match.group(1),
                 dict(source_file=source, source_location='L'+str(text.count('\n',0,match.start())+1),
                      uri=uri, confidence='EXTRACTED', confidence_score=1.0))

for e in raw['links']:
    source, target = mapping.get(e['source']), mapping.get(e['target'])
    if not source or not target:
        continue
    is_doc = e.get('source_file') in docs
    if is_doc or e.get('relation') in {'calls', 'navigates', 'implements', 'inherits'}:
        add_edge(source, target, e['relation'],
                 {k: v for k, v in e.items() if k not in ('also_seen', 'weight')})

# The default view is undirected. Store every relationship and its direction in
# evidence before combining equal endpoint pairs, rather than losing variants.
pairs = {}
for e in edges.values():
    key = tuple(sorted((e['source'], e['target'])))
    if key not in pairs:
        pairs[key] = {**e, 'relations': [], 'evidence': []}
    pair = pairs[key]
    pair['relations'].append(e['relation'])
    pair['evidence'].extend(e['evidence'])
for pair in pairs.values():
    pair['relations'] = sorted(set(pair['relations']))
    if len(pair['relations']) > 1:
        pair['relation'] = ' / '.join(pair['relations'])
extraction = dict(nodes=list(nodes.values()), edges=list(pairs.values()), hyperedges=[], input_tokens=0, output_tokens=0)
OUT.joinpath('.graphify_extract.json').write_text(json.dumps(extraction, indent=2))
files = {'code': [str(ROOT / p) for p in sources + ['pubspec.yaml']],
         'document': [str(ROOT / p) for p in sorted(docs)]}
detection = dict(files=files, total_files=sum(map(len,files.values())),
                 total_words=sum(len(Path(p).read_text().split()) for ps in files.values() for p in ps),
                 needs_graph=True, skipped_sensitive=[])
OUT.joinpath('.graphify_detect.json').write_text(json.dumps(detection))
summary = dict(before_nodes=len(raw['nodes']), before_edges=len(raw['links']),
               curated_nodes=len(nodes), curated_edges=len(pairs), code_files=len(sources),
               document_files=len(docs), config_files=1, unresolved_local_imports=unresolved,
               granularity='file and document concept',
               excluded_visual_files=sorted(decorative),
               source_files=sources + ['pubspec.yaml'] + sorted(docs),
               relations=dict(Counter(e['relation'] for e in edges.values())))
OUT.joinpath('curation.json').write_text(json.dumps(summary, indent=2))
assert nodes and all(e['source'] in nodes and e['target'] in nodes for e in edges.values())
assert not any(n.get('file_type') == 'image' for n in nodes.values())
print(json.dumps({k:v for k,v in summary.items() if k not in ('source_files','excluded_visual_files')},indent=2))

from graphify.build import build_from_json
from graphify.cluster import cluster, score_all
from graphify.analyze import god_nodes, surprising_connections, suggest_questions
from graphify.export import to_json
from graphify.diagnostics import diagnose_extraction, format_diagnostic_report

os.chdir(ROOT)
G = build_from_json(extraction, root=str(ROOT), directed=False)
communities = cluster(G)
cohesion = score_all(G, communities)
anchors = [
    ('app_router.dart', 'Navigasi dan Pengaturan'),
    ('Final revision requirements', 'Kebutuhan Fitur Akhir'),
    ('VBat Ponsel', 'Arsitektur dan Lingkup Produk'),
    ('analytics_tracker.dart', 'Katalog Toko dan Sponsor'),
    ('auth_bloc.dart', 'Autentikasi dan Data Kelas'),
    ('session_manager.dart', 'Sesi dan Membership'),
    ('main.dart', 'Layanan Inti dan Video'),
    ('course_detail_page.dart', 'Akses dan Detail Kelas'),
    ('onboarding_page.dart', 'Alur Onboarding'),
]
labels = {}
for cid, members in communities.items():
    member_labels = {G.nodes[n].get('label', n) for n in members}
    labels[cid] = next((title for anchor, title in anchors if anchor in member_labels),
                       'Modul ' + sorted(member_labels)[0].removesuffix('.dart').replace('_',' '))
assert to_json(G, communities, str(OUT/'graph.json'), force=True, community_labels=labels)
OUT.joinpath('.graphify_labels.json').write_text(json.dumps({str(k):v for k,v in labels.items()}))
diagnostic = diagnose_extraction(extraction, directed=False, root=str(ROOT))
OUT.joinpath('GRAPH_HEALTH.txt').write_text(format_diagnostic_report(diagnostic))
assert diagnostic['dangling_endpoint_edges'] == diagnostic['self_loop_edges'] == 0
assert diagnostic['undirected_same_endpoint_collapsed_edges'] == 0
gods = god_nodes(G)
questions = suggest_questions(G, communities, labels)
report = [
    '# Graph VBAT Ponsel setelah kurasi',
    f"\n{len(G)} node · {G.number_of_edges()} hubungan · {len(communities)} komunitas.",
    '\n## Cakupan',
    f"- {len(sources)} file Dart di lib/, pubspec.yaml, README.md, dan final_requirements_vbatponsel.md.",
    '- Node kode diringkas pada tingkat file; daftar simbol disimpan pada atribut symbols.',
    '- Ikon, gambar, video, kode platform bawaan, dan widget dekoratif tidak dimasukkan.',
    '- Hubungan import lokal dibaca langsung dari sumber. Hubungan lain dipertahankan dari graph awal dengan bukti asal.',
    '- Beberapa jenis hubungan pada pasangan file yang sama digabung; atribut relations dan evidence mempertahankan rinciannya.',
    '- Hubungan antarfile tidak membuktikan urutan eksekusi saat runtime.',
    '- Cadangan lengkap tersedia di backups/before-curation/. Tidak ada kode aplikasi yang diubah.',
    '\n## Pemeriksaan',
    '- Tidak ada endpoint hilang, self-loop, atau hubungan yang hilang akibat penggabungan endpoint.',
    '- Semua import lokal yang diperiksa merujuk ke file yang ada.',
    '- Token ekstraksi baru: tidak ada panggilan model tambahan untuk kurasi deterministik ini. Pemakaian token sesi tidak tersedia.',
    '- graphify-out/ berada di working tree Git dan belum di-commit.',
    '\n## Komunitas',
]
for cid,members in communities.items():
    report.append(f'- {labels[cid]}: {len(members)} node; kohesi {cohesion[cid]}.')
report.extend(['\n## Penggunaan',
    '- graph.html: tampilan interaktif; graph.json: data untuk penelusuran.',
    '- curation.json: cakupan dan statistik kurasi; GRAPH_HEALTH.txt: diagnostik.',
    '- Jalankan ulang curate_graph.py memakai interpreter di .graphify_python untuk menyusun ulang tampilan ini.',
    '- Skrip memakai graph cadangan sebagai baseline simbol dan dokumen. Import lokal dibaca dari kode saat skrip dijalankan. Setelah perubahan kode besar, ekstraksi baseline perlu diperbarui terlebih dahulu.',
    '- Perintah graphify update biasa menghasilkan graph simbol dan dapat menambah detail kembali; jalankan kurasi setelah memperbarui baseline untuk mempertahankan tampilan ringkas.',
])
OUT.joinpath('GRAPH_REPORT.md').write_text('\n'.join(report)+'\n')
summary.update(final_nodes=len(G), final_edges=G.number_of_edges(), communities=len(communities),
               missing_endpoints=0, endpoint_collapses=0)
OUT.joinpath('curation.json').write_text(json.dumps(summary,indent=2))
import sys
from graphify.__main__ import main
previous_argv = sys.argv
try:
    sys.argv = ['graphify', 'export', 'html']
    main()
finally:
    sys.argv = previous_argv
print(f'Curated graph ready: {len(G)} nodes, {G.number_of_edges()} edges, {len(communities)} communities')
