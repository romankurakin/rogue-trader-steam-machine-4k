// Makes all types, methods and fields of .NET assemblies public.
// The mod patches private game code. The C# compiler needs public members to compile it.
// At run time, Mono ignores the access checks because the mod has IgnoresAccessChecksTo attributes.
//
// Usage: publicizer <output folder> <assembly>...
using dnlib.DotNet;
using dnlib.DotNet.Writer;

if (args.Length < 2) {
    Console.Error.WriteLine("Usage: publicizer <output folder> <assembly>...");
    return 2;
}

string outDir = args[0];
Directory.CreateDirectory(outDir);

foreach (string path in args.Skip(1)) {
    ModuleDefMD module = ModuleDefMD.Load(path, ModuleDef.CreateModuleContext());

    foreach (TypeDef type in module.GetTypes()) {
        // Do not change compiler-generated types (closures, iterators, anonymous types).
        if (type.Name.StartsWith("<")) {
            continue;
        }

        type.Visibility = type.IsNested ? TypeAttributes.NestedPublic : TypeAttributes.Public;

        // An event and its backing field have the same name. A public backing field makes
        // the event ambiguous for the compiler, thus keep these fields as they are.
        var eventNames = new HashSet<string>(type.Events.Select(e => e.Name.String));

        foreach (MethodDef method in type.Methods) {
            bool accessor = method.IsGetter || method.IsSetter || method.IsAddOn || method.IsRemoveOn;
            if (IsCompilerGenerated(method) && !accessor) {
                continue;
            }

            // Explicit interface implementations have a dot in the name. Keep them private.
            if (method.Overrides.Count > 0 && method.Name.String.Contains('.') && !method.IsConstructor) {
                continue;
            }

            method.Access = MethodAttributes.Public;
        }

        foreach (FieldDef field in type.Fields) {
            if (IsCompilerGenerated(field) || field.Name.StartsWith("<") || eventNames.Contains(field.Name.String)) {
                continue;
            }

            field.Access = FieldAttributes.Public;
        }
    }

    var options = new ModuleWriterOptions(module) { Logger = DummyLogger.NoThrowInstance };
    options.MetadataOptions.Flags |= MetadataFlags.KeepOldMaxStack | MetadataFlags.PreserveAll;
    module.Write(Path.Combine(outDir, Path.GetFileName(path)), options);
}

Console.WriteLine($"Publicized {args.Length - 1} assemblies.");
return 0;

static bool IsCompilerGenerated(IHasCustomAttribute member) =>
    member.CustomAttributes.Any(a => a.TypeFullName == "System.Runtime.CompilerServices.CompilerGeneratedAttribute");
