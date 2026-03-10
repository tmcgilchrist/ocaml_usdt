#!/bin/bash
RUNTIME="../../runtime/ocamlrun"
OCAMLC="../../ocamlc"
sed -i.bak "1s|.*|#!$(pwd)/${RUNTIME}|" $OCAMLC
$OCAMLC -o test_gc test_gc.ml
