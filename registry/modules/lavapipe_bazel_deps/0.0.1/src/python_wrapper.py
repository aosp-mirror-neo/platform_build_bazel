import os
import subprocess
import sys

if __name__ == "__main__":
    # If the script is invoked with arguments, we pass them to the underlying python executable.
    # On Windows, rules_python populates sys.path in-process rather than via PYTHONPATH, so
    # propagate sys.path into PYTHONPATH for the child process.
    # Clear PYTHONSAFEPATH (set by rules_python 2.x on Python 3.11+) so mesa3d codegen scripts
    # can still import sibling modules from their own directory on sys.path[0].
    if len(sys.argv) > 1:
        env = os.environ.copy()
        env.pop("PYTHONSAFEPATH", None)
        existing_pythonpath = env.get("PYTHONPATH", "")
        new_pythonpath = os.pathsep.join(p for p in sys.path if p)
        if existing_pythonpath:
            env["PYTHONPATH"] = existing_pythonpath + os.pathsep + new_pythonpath
        else:
            env["PYTHONPATH"] = new_pythonpath
        cmd = [sys.executable] + sys.argv[1:]
        try:
            subprocess.check_call(cmd, env=env)
        except subprocess.CalledProcessError as e:
            sys.exit(e.returncode)
    else:
        # If no arguments, just run the interpreter interactively
        subprocess.check_call([sys.executable])
