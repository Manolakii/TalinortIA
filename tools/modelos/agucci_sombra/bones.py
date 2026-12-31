"""Los huesos de la Sombra son los del Agucci normal: python bones.py <modelo.npz> <salida.npz>"""
import os, runpy, sys
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "agucci"); sys.path.insert(0, A); runpy.run_path(os.path.join(A, "bones.py"))
