export default async function handler(req, res) {
    if (req.method !== "POST") {
        return res.status(405).json({
            error: "Método não permitido."
        });
    }

    const { action, password } = req.body || {};

    // Validar senha do painel
    if (!process.env.APP_PASSWORD ||
        password !== process.env.APP_PASSWORD) {
        return res.status(401).json({
            error: "Senha incorreta."
        });
    }

    // Validar ação
    const allowedActions = ["start", "stop", "status"];

    if (!allowedActions.includes(action)) {
        return res.status(400).json({
            error: "Ação inválida."
        });
    }

    const token = process.env.GITHUB_TOKEN;
    const codespace = process.env.CODESPACE_NAME;

    if (!token || !codespace) {
        return res.status(500).json({
            error: "Configurações do GitHub não encontradas."
        });
    }

    // Encerramento seguro do Terraria antes de parar o Codespace
    if (action === "stop") {
        const controlUrl = process.env.CODESPACE_CONTROL_URL;
        const controlToken = process.env.CODESPACE_CONTROL_TOKEN;

        if (!controlUrl || !controlToken) {
            return res.status(500).json({
                error: "Configurações da API de controle não encontradas."
            });
        }

        try {
            const controlResponse = await fetch(
                `${controlUrl.replace(/\/+$/, "")}/stop`,
                {
                    method: "POST",
                    headers: {
                        "Authorization": `Bearer ${controlToken}`
                    },
                    signal: AbortSignal.timeout(70000)
                }
            );

            const controlText = await controlResponse.text();

            let controlData = {};

            try {
                controlData = JSON.parse(controlText);
            } catch {
                controlData = {};
            }

            if (!controlResponse.ok || !controlData.success) {
                return res.status(502).json({
                    error: "Não foi possível confirmar o encerramento do Terraria.",
                    details: controlData.error || "API de controle recusou a solicitação."
                });
            }

        } catch (error) {
            return res.status(502).json({
                error: "Falha ao comunicar com a API do Codespace. O ambiente não foi desligado."
            });
        }
    }

    // Comunicação com a API do GitHub
    const baseUrl =
        `https://api.github.com/user/codespaces/${encodeURIComponent(codespace)}`;

    const url = action === "status"
        ? baseUrl
        : `${baseUrl}/${action}`;

    try {
        const response = await fetch(url, {
            method: action === "status" ? "GET" : "POST",
            headers: {
                "Accept": "application/vnd.github+json",
                "Authorization": `Bearer ${token}`,
                "X-GitHub-Api-Version": "2022-11-28"
            }
        });

        const responseText = await response.text();

        let data = {};

        try {
            data = JSON.parse(responseText);
        } catch {
            data = {};
        }

        if (!response.ok) {
            return res.status(response.status).json({
                error: data.message || "Erro na API do GitHub."
            });
        }

        return res.status(200).json({
            success: true,
            state: data.state || "Solicitação recebida",
            message: action === "status"
                ? "Status consultado."
                : action === "stop"
                    ? "Terraria encerrado e parada do Codespace solicitada."
                    : "Solicitação de inicialização enviada."
        });

    } catch (error) {
        return res.status(500).json({
            error: "Falha na comunicação com o GitHub."
        });
    }
}
