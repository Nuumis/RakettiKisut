"""Makes the sculpted models of the game: models/NAME.res from the files in models/ that
describe them (each has a dictionary MODELS of name -> function that returns a clay.Model).

    python models/make_models.py PATH-TO-GODOT            all of them
    python models/make_models.py PATH-TO-GODOT fox deer   only these (or whole files, e.g. animals)

The files that describe models: every .py here except this one and clay.py. The results
are kept with the code, so the game itself needs neither Python nor this script.
"""
import glob
import importlib
import multiprocessing
import os
import shutil
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)


def _one(job):
    where, name = job
    module = importlib.import_module(where)
    model = module.MODELS[name]()
    if model.name != name:
        raise ValueError("%s calls itself %s" % (name, model.name))
    model.save()
    return name


def main():
    godot, wanted = sys.argv[1], sys.argv[2:]
    jobs = []
    for path in sorted(glob.glob(os.path.join(HERE, "*.py"))):
        where = os.path.splitext(os.path.basename(path))[0]
        if where in ("clay", "make_models"):
            continue
        for name in importlib.import_module(where).MODELS:
            if not wanted or name in wanted or where in wanted:
                jobs.append((where, name))
    if not jobs:
        sys.exit("no such model")
    began = time.time()
    raw = os.path.join(HERE, "raw")
    shutil.rmtree(raw, ignore_errors=True)
    if len(jobs) > 2:
        with multiprocessing.Pool(min(4, len(jobs))) as pool:
            names = pool.map(_one, jobs, chunksize=1)
    else:
        names = [_one(job) for job in jobs]
    subprocess.run([godot, "--headless", "--path", os.path.dirname(HERE), "--script", "res://models/bake.gd", "--", *names], check=True, timeout=300)
    shutil.rmtree(raw, ignore_errors=True)
    print("%d models in %.1f s" % (len(names), time.time() - began))


if __name__ == "__main__":
    main()
