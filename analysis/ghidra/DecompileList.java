// Decompile a list of function entry points without whole-program analysis.
// args: <list file: "hexaddr size" per line> <out dir>
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.address.*;
import ghidra.app.cmd.disassemble.DisassembleCommand;
import java.io.*;
import java.nio.file.*;
import java.util.*;

public class DecompileList extends GhidraScript {
	@Override
	public void run() throws Exception {
		String[] a = getScriptArgs();
		List<String> lines = Files.readAllLines(Paths.get(a[0]));
		String outDir = a[1];
		new File(outDir).mkdirs();
		// pass 1: disassemble + create functions at every entry
		for (String l : lines) {
			Address ad = toAddr(Long.parseUnsignedLong(l.split(" ")[0], 16));
			if (getFunctionAt(ad) == null) {
				new DisassembleCommand(ad, null, true).applyTo(currentProgram, monitor);
				createFunction(ad, null);
			}
		}
		DecompInterface di = new DecompInterface();
		di.openProgram(currentProgram);
		PrintWriter idx = new PrintWriter(new FileWriter(outDir + "/INDEX.txt"));
		int ok = 0;
		for (String l : lines) {
			Address ad = toAddr(Long.parseUnsignedLong(l.split(" ")[0], 16));
			Function f = getFunctionAt(ad);
			if (f == null) { idx.println(l + "\tNOFUNC"); continue; }
			DecompileResults r = di.decompileFunction(f, 120, monitor);
			String c = r.decompileCompleted() ? r.getDecompiledFunction().getC() : "// failed: " + r.getErrorMessage();
			try (PrintWriter w = new PrintWriter(new FileWriter(outDir + "/" + ad.toString() + ".c"))) { w.println(c); }
			idx.println(l + "\t" + (r.decompileCompleted() ? "ok" : "fail") + "\t" + c.length());
			if (r.decompileCompleted()) ok++;
		}
		idx.close();
		println("DECOMPILED " + ok + "/" + lines.size());
	}
}
