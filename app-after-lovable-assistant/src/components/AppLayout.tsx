import { Link, NavLink, Outlet, useNavigate } from "react-router-dom";
import { Button } from "@/components/ui/button";
import { useAuth } from "@/hooks/useAuth";
import { useProfile } from "@/hooks/useWorkspace";

const links = [
  { to: "/dashboard", label: "Dashboard" },
  { to: "/invoices", label: "Invoices" },
  { to: "/settings", label: "Settings" },
];

export function AppLayout() {
  const { signOut } = useAuth();
  const { data: profile } = useProfile();
  const navigate = useNavigate();

  return (
    <div className="min-h-screen bg-muted/40">
      <header className="border-b bg-background">
        <div className="container flex h-16 items-center justify-between">
          <Link to="/dashboard" className="text-lg font-semibold text-primary">
            Acme
          </Link>
          <nav className="flex items-center gap-4 text-sm">
            {links.map((link) => (
              <NavLink key={link.to} to={link.to} className={({ isActive }) => (isActive ? "font-medium" : "text-muted-foreground")}>
                {link.label}
              </NavLink>
            ))}
            {profile?.role === "admin" && (
              <NavLink to="/admin" className="text-muted-foreground">
                Admin
              </NavLink>
            )}
            <Button
              variant="outline"
              size="sm"
              onClick={async () => {
                await signOut();
                navigate("/auth");
              }}
            >
              Sign out
            </Button>
          </nav>
        </div>
      </header>
      <main className="container py-8">
        <Outlet />
      </main>
    </div>
  );
}
