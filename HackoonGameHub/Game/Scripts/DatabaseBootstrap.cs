#nullable enable
using System;
using System.IO;
using Godot;
using Repository.Postgress;

/// <summary>
/// Prepara os caminhos do PostgreSQL portátil antes de qualquer conexão.
///
/// No editor, os binários são copiados pelo Repository.csproj para a pasta
/// de build. No executável exportado, o plugin de exportação copia o
/// PostgreSQL para junto do .exe/.x86_64 e os dados vão para uma pasta
/// gravável do usuário (user://), que funciona mesmo quando o jogo está
/// instalado em uma pasta somente leitura.
/// </summary>
public partial class DatabaseBootstrap : Node
{
    private static string PastaDaPlataforma()
    {
        if (OperatingSystem.IsWindows())
        {
            return "windows";
        }

        if (OperatingSystem.IsLinux())
        {
            return "linux";
        }

        if (OperatingSystem.IsMacOS())
        {
            return "macos";
        }

        return OperatingSystem.IsWindows() ? "windows" : "linux";
    }

    public override void _Ready()
    {
        try
        {
            string pasta = PastaDaPlataforma();
            bool noEditor = OS.HasFeature("editor");

            string raiz;
            string dados;

            if (noEditor)
            {
                // A pasta de build já contém pgsql/windows ou pgsql/linux
                // copiada pelo Repository.csproj.
                raiz = Path.Combine(AppContext.BaseDirectory, "pgsql", pasta);
                dados = Path.Combine(raiz, "data");
            }
            else
            {
                // O plugin de exportação coloca o PostgreSQL ao lado do
                // executável. Os dados ficam em user:// para não depender de
                // permissão de escrita na pasta de instalação.
                string pastaExe = OS.GetExecutablePath().GetBaseDir();
                raiz = Path.Combine(pastaExe, "pgsql", pasta);
                dados = Path.Combine(OS.GetUserDataDir(), "postgres");
            }

            DB.ConfigurarCaminhos(raiz, dados);

            string binario = Path.Combine(raiz, "bin",
                OperatingSystem.IsWindows() ? "pg_ctl.exe" : "pg_ctl");

            GD.Print($"[DB] PostgreSQL portátil: {raiz}");
            GD.Print($"[DB] Dados do banco: {dados}");

            if (!File.Exists(binario))
            {
                GD.PrintErr($"[DB] Binários do PostgreSQL não encontrados em '{raiz}'. " +
                            "No editor, recompile o projeto; no executável, exporte novamente " +
                            "com o plugin Hackoon DB Export ativo.");
            }

            if (Array.Exists(OS.GetCmdlineUserArgs(), a => a == "--db-test"))
            {
                _ = TestarBancoAsync();
            }
        }
        catch (Exception e)
        {
            GD.PrintErr("[DB] Falha ao preparar o PostgreSQL portátil: " + e);
        }
    }

    /// <summary>
    /// Diagnóstico usado na validação do executável exportado:
    /// inicia o banco, cria as tabelas e encerra o processo.
    /// </summary>
    private async System.Threading.Tasks.Task TestarBancoAsync()
    {
        try
        {
            GD.Print("[DB-TEST] Conectando ao PostgreSQL portátil...");
            string resultado = await DB.Connect();
            GD.Print($"[DB-TEST] {resultado}");
            GD.Print($"[DB-TEST] Dados em: {DB.CaminhoDados}");
            DB.StopLocalServer();
            GD.Print("[DB-TEST] SUCESSO");
            GetTree().Quit(0);
        }
        catch (Exception e)
        {
            GD.PrintErr("[DB-TEST] FALHA: " + e);
            GetTree().Quit(1);
        }
    }
}
