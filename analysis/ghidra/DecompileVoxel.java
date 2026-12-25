// Ghidra headless post-script: decompile every function that references a claude_voxel / claude_ui
// error string (Godot's ERR_FAIL macros embed FUNCTION_STR), plus their direct callees in the module.
import ghidra.app.script.GhidraScript;
import ghidra.app.decompiler.*;
import ghidra.program.model.listing.*;
import ghidra.program.model.address.*;
import ghidra.program.model.symbol.*;
import ghidra.program.model.data.*;
import java.io.*;
import java.util.*;

public class DecompileVoxel extends GhidraScript {
	@Override
	public void run() throws Exception {
		String outDir = getScriptArgs().length > 0 ? getScriptArgs()[0] : "/tmp/decomp";
		new File(outDir).mkdirs();
		String[] keys = {"VoxelVolume::", "VoxelConditions::", "VoxelLiquid::", "MatterSim::", "WebView::", "voxel_volume.cpp", "voxel_conditions.cpp", "voxel_liquid.cpp", "matter_sim.cpp", "VoxelVolume sky", "VoxelVolume chunks"};
		Set<Function> funcs = new LinkedHashSet<>();
		Map<Function, String> why = new HashMap<>();
		DataIterator it = currentProgram.getListing().getDefinedData(true);
		while (it.hasNext() && !monitor.isCancelled()) {
			Data d = it.next();
			if (!(d.getValue() instanceof String)) continue;
			String s = (String) d.getValue();
			for (String k : keys) {
				if (!s.contains(k)) continue;
				for (Reference r : getReferencesTo(d.getAddress())) {
					Function f = getFunctionContaining(r.getFromAddress());
					if (f != null) { funcs.add(f); why.merge(f, s, (a, b) -> a.contains(b) ? a : a + " | " + b); }
				}
			}
		}
		// one level of callees, so helpers (noise, mesher inner loops) come along
		Set<Function> extra = new LinkedHashSet<>();
		for (Function f : funcs) for (Function c : f.getCalledFunctions(monitor)) if (!funcs.contains(c) && !c.isThunk() && c.getBody().getNumAddresses() < 20000) extra.add(c);
		DecompInterface di = new DecompInterface();
		di.openProgram(currentProgram);
		PrintWriter idx = new PrintWriter(new FileWriter(outDir + "/INDEX.txt"));
		int n = 0;
		List<Function> all = new ArrayList<>(funcs); all.addAll(extra);
		for (Function f : all) {
			DecompileResults res = di.decompileFunction(f, 180, monitor);
			String name = String.format("%03d_%s", n++, f.getEntryPoint().toString());
			String tag = why.getOrDefault(f, "(callee)");
			idx.println(name + "\t" + f.getBody().getNumAddresses() + "\t" + tag.replace("\n", " ").substring(0, Math.min(200, tag.length())));
			try (PrintWriter w = new PrintWriter(new FileWriter(outDir + "/" + name + ".c"))) {
				w.println("// " + tag.replace("\n", " "));
				w.println(res.decompileCompleted() ? res.getDecompiledFunction().getC() : "// decompile failed: " + res.getErrorMessage());
			}
		}
		idx.close();
		println("DECOMPILED " + all.size() + " functions -> " + outDir);
	}
}
