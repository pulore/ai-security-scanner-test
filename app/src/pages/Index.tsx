import { Link } from "react-router-dom";
import { Button } from "@/components/ui/button";

const Index = () => {
  return (
    <div className="flex min-h-screen flex-col items-center justify-center gap-6 bg-muted/40 p-8 text-center">
      <h1 className="text-4xl font-bold text-primary">Acme</h1>
      <p className="max-w-md text-lg text-muted-foreground">
        One place to share projects, files and invoices with your clients.
      </p>
      <div className="flex gap-3">
        <Button asChild>
          <Link to="/auth">Get started</Link>
        </Button>
        <Button variant="outline" asChild>
          <Link to="/pricing">See plans</Link>
        </Button>
      </div>
    </div>
  );
};

export default Index;
