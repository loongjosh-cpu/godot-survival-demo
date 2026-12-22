import os, stat, time, json, heapq
from pathlib import Path
from collections import defaultdict

cutoff = time.mktime(time.strptime('2026-11-04 23:00:00', '%Y-%m-%d %H:%M:%S'))
roots = [r'C:\Users\20694', r'C:\ProgramData', r'C:\Windows', r'C:\Program Files', r'C:\Program Files (x86)', r'C:\$Recycle.Bin']
totals = defaultdict(int)
recent = defaultdict(int)
big, newbig = [], []
errors = 0
started = time.time()
for root in roots:
    stack = [root]
    while stack:
        directory = stack.pop()
        try:
            with os.scandir(directory) as entries:
                for entry in entries:
                    try:
                        s = entry.stat(follow_symlinks=False)
                        if getattr(s, 'st_file_attributes', 0) & 0x400:
                            continue
                        if stat.S_ISDIR(s.st_mode):
                            stack.append(entry.path)
                            continue
                        if not stat.S_ISREG(s.st_mode):
                            continue
                        parts = Path(entry.path).parts
                        for depth in range(2, min(len(parts), 7)):
                            key = str(Path(*parts[:depth]))
                            totals[key] += s.st_size
                            if s.st_mtime >= cutoff:
                                recent[key] += s.st_size
                        record = (s.st_size, entry.path, time.strftime('%Y-%m-%d %H:%M:%S',time.localtime(s.st_mtime)), time.strftime('%Y-%m-%d %H:%M:%S',time.localtime(s.st_ctime)))
                        if s.st_size >= 100*1024**2:
                            heapq.heappush(big, record)
                            if len(big) > 70: heapq.heappop(big)
                        if s.st_mtime >= cutoff and s.st_size >= 10*1024**2:
                            heapq.heappush(newbig, record)
                            if len(newbig) > 60: heapq.heappop(newbig)
                    except OSError:
                        errors += 1
        except OSError:
            errors += 1
    print(json.dumps({'scanned':root,'elapsed_s':round(time.time()-started),'errors':errors}), flush=True)
result = {'totals':dict(sorted(totals.items(),key=lambda x:-x[1])), 'recent_modified_totals':dict(sorted(recent.items(),key=lambda x:-x[1])), 'largest_files':sorted(big,reverse=True), 'recent_large_files':sorted(newbig,reverse=True), 'errors':errors,'elapsed_s':round(time.time()-started)}
out = Path(__file__).with_name('c_space_audit.json')
out.write_text(json.dumps(result,ensure_ascii=False,indent=2),encoding='utf-8')
print('RESULT '+str(out),flush=True)
