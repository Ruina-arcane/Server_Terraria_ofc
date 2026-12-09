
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

        const data = await response.json();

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
                : `Solicitação de ${action} enviada.`
        });

    } catch (error) {
        return res.status(500).json({
            error: "Falha na comunicação com o GitHub."
        });
    }
}
