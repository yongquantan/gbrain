cat > /tmp/mkpdf.py <<'PYEOF'
import sys
def pdf(path, pages, size):
    objects = [b'<< /Type /Catalog /Pages 2 0 R >>', None, b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>']
    kids = []
    for lines in pages:
        body = ('BT /F1 %d Tf 40 700 Td %d TL ' % (size, size * 2) + ' '.join('(%s) Tj T*' % line for line in lines) + ' ET').encode()
        objects.append(b'<< /Length %d >>\nstream\n' % len(body) + body + b'\nendstream')
        objects.append(b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents %d 0 R /Resources << /Font << /F1 3 0 R >> >> >>' % len(objects))
        kids.append('%d 0 R' % len(objects))
    objects[1] = ('<< /Type /Pages /Kids [%s] /Count %d >>' % (' '.join(kids), len(kids))).encode()
    out, offsets = b'%PDF-1.4\n', []
    for number, item in enumerate(objects, 1):
        offsets.append(len(out))
        out += b'%d 0 obj\n' % number + item + b'\nendobj\n'
    start = len(out)
    out += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objects) + 1) + b''.join(b'%010d 00000 n \n' % o for o in offsets)
    out += b'trailer << /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objects) + 1, start)
    open(path, 'wb').write(out)

pdf('/tmp/plan.pdf', [['Heron itinerary page %d line %d' % (p, n) for n in range(1, 13)] for p in range(1, 8)], 14)
PYEOF
python3 /tmp/mkpdf.py
cd apple/helper
W=Sources/HelperCore/Worker.swift; cp $W /tmp/Worker.orig
try() { # try <name> <services to add>
  cp /tmp/Worker.orig $W
  for s in $2; do sed -i '' "s/^        \"com.apple.ANECompilerService\",/        \"com.apple.ANECompilerService\", \"$s\",/" $W; done
  [ -z "$3" ] || python3 -c "
import sys; p='$W'; s=open(p).read(); s=s.replace('        (deny file-link','        '+sys.argv[1]+'\n        (deny file-link'); open(p,'w').write(s)" "$3"
  swift build 2>&1 | grep -E 'error|Build comp'
  start=$(date '+%Y-%m-%d %H:%M:%S')
  .build/debug/gbrain-apple-helper extract-worker 1 3 20 100000000 200000 < /tmp/plan.pdf > /tmp/out 2>/tmp/err; code=$?
  echo "== $1: exit $code, $(grep -c '"page":' /tmp/out) pages, $(head -c 160 /tmp/out | tr '\n' ' ')"; head -c 600 /tmp/err
  sleep 2
  sudo log show --start "$start" --style compact --predicate 'sender == "Sandbox" AND eventMessage CONTAINS "gbrain-apple-helper"' | sed -E 's/.*gbrain-apple-helper\([0-9]+\)/   /' | sort | uniq -c | sort -rn | grep -v Timestamp | head -14
}
try current ""
sleep 6; f=$(ls -t ~/Library/Logs/DiagnosticReports/*apple-helper* 2>/dev/null | head -1); echo "report: $f"; [ -n "$f" ] && python3 - "$f" <<'PY'
import json,sys
t=open(sys.argv[1]).read().split('\n',1)[1]; d=json.loads(t); print(d.get('exception'),d.get('termination'),json.dumps(d.get('asi'))[:800])
im=d['usedImages']
for th in d['threads']:
    if th.get('triggered'):
        for fr in th['frames'][:28]: print('  ',im[fr['imageIndex']].get('name'),fr.get('symbol'))
PY
try "lsd.mapdb" "com.apple.lsd.mapdb"
try "fonts" "com.apple.fonts com.apple.FontObjectsServer"
try "both" "com.apple.lsd.mapdb com.apple.fonts com.apple.FontObjectsServer"
try "old file rules" "" "(allow file-ioctl file-read-xattr file-issue-extension file-map-executable)"
cp /tmp/Worker.orig $W
swift test --filter AttachmentTests 2>&1 | grep -E 'error|✘|recorded|Test run|Suite' | cut -c1-300
exit 0
